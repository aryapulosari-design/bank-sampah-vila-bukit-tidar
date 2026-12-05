use std::{cell::RefCell, rc::Rc};

use js_sys::Date;
use serde::{Deserialize, de::DeserializeOwned};
use serde_json::Value;
use wasm_bindgen::prelude::*;
use wasm_bindgen_futures::{JsFuture, spawn_local};
use web_sys::{
    AbortController, Document, Element, Event, HtmlSelectElement, Request, RequestCredentials,
    RequestInit, Response, Url, Window,
};

mod view;

const HOUR: f64 = 3_600_000.0;
const DAY: f64 = 24.0 * HOUR;
const WIB: f64 = 7.0 * HOUR;
const SECTIONS: [Section; 4] = [
    Section::Schedule,
    Section::Materials,
    Section::Reports,
    Section::News,
];

#[derive(Clone, Copy)]
enum Section {
    Schedule,
    Materials,
    Reports,
    News,
}

impl Section {
    fn id(self) -> &'static str {
        match self {
            Self::Schedule => "schedule-data",
            Self::Materials => "materials-data",
            Self::Reports => "reports-data",
            Self::News => "news-data",
        }
    }

    fn query(self) -> (&'static str, &'static str, &'static str, &'static str) {
        match self {
            Self::Schedule => (
                "jadwal_publik",
                "mulai,lokasi,kontak_resmi,status",
                "mulai.asc",
                "12",
            ),
            Self::Materials => ("material_publik", "nama,satuan", "nama.asc", "100"),
            Self::Reports => (
                "laporan_publik",
                "periode,revisi,agregat,alasan_revisi,terbit",
                "periode.desc",
                "24",
            ),
            Self::News => ("berita_publik", "judul,url,tanggal", "tanggal.desc", "12"),
        }
    }
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
struct Config {
    mode: String,
    #[serde(default)]
    supabase_url: String,
    #[serde(default)]
    publishable_key: String,
}

#[derive(Clone)]
enum Source {
    Demo,
    Supabase { origin: String, key: String },
}

impl Source {
    fn from_config(config: Config) -> Result<Self, JsValue> {
        if config.mode == "demo" {
            return Ok(Self::Demo);
        }
        let url = Url::new(&config.supabase_url)?;
        if !matches!(config.mode.as_str(), "staging" | "production")
            || url.protocol() != "https:"
            || !url.username().is_empty()
            || !url.password().is_empty()
            || !config.publishable_key.starts_with("sb_publishable_")
        {
            return Err(JsValue::from_str("Konfigurasi portal belum lengkap"));
        }
        Ok(Self::Supabase {
            origin: url.origin(),
            key: config.publishable_key,
        })
    }

    async fn rows(&self, window: &Window, section: Section) -> Result<Vec<Value>, JsValue> {
        let Self::Supabase { origin, key } = self else {
            return Ok(demo_rows(section));
        };
        let (table, columns, order, limit) = section.query();
        let url = Url::new(&format!("{origin}/rest/v1/{table}"))?;
        let params = url.search_params();
        params.set("select", columns);
        params.set("order", order);
        params.set("limit", limit);
        if let Section::Schedule = section {
            params.set("mulai", &format!("gte.{}", iso_date(today_wib())));
        }
        fetch_json(window, &url.href(), Some(key)).await
    }
}

async fn fetch_json<T: DeserializeOwned>(
    window: &Window,
    url: &str,
    key: Option<&str>,
) -> Result<T, JsValue> {
    let controller = AbortController::new()?;
    let options = RequestInit::new();
    options.set_credentials(RequestCredentials::Omit);
    options.set_signal(Some(&controller.signal()));
    let request = Request::new_with_str_and_init(url, &options)?;
    if let Some(key) = key {
        request.headers().set("apikey", key)?;
    }

    let abort = Closure::once(move || controller.abort());
    let timer = window.set_timeout_with_callback_and_timeout_and_arguments_0(
        abort.as_ref().unchecked_ref(),
        9_000,
    )?;
    let result = async {
        let response: Response = JsFuture::from(window.fetch_with_request(&request))
            .await?
            .dyn_into()?;
        if !response.ok() {
            return Err(JsValue::from_str("Layanan gagal merespons"));
        }
        let text = JsFuture::from(response.text()?)
            .await?
            .as_string()
            .unwrap_or_default();
        serde_json::from_str(&text).map_err(|error| JsValue::from_str(&error.to_string()))
    }
    .await;
    window.clear_timeout_with_handle(timer);
    result
}

struct Portal {
    window: Window,
    document: Document,
    source: RefCell<Option<Source>>,
    reports: RefCell<Vec<Value>>,
}

impl Portal {
    async fn load(self: Rc<Self>) {
        let result = fetch_json(&self.window, "config.json", None)
            .await
            .and_then(Source::from_config);
        match result {
            Ok(source) => {
                if matches!(source, Source::Demo) {
                    let _ = self
                        .document
                        .get_element_by_id("simulation")
                        .expect("demo notice exists")
                        .remove_attribute("hidden");
                }
                self.source.replace(Some(source));
                for section in SECTIONS {
                    self.render(section);
                }
            }
            Err(_) => {
                for section in SECTIONS {
                    let target = self
                        .document
                        .get_element_by_id(section.id())
                        .expect("section exists");
                    self.show_error(section, &target);
                }
            }
        }
    }

    fn render(self: &Rc<Self>, section: Section) {
        let Some(source) = self.source.borrow().clone() else {
            let _ = self.window.location().reload();
            return;
        };
        let target = self
            .document
            .get_element_by_id(section.id())
            .expect("section exists");
        let _ = target.set_attribute("aria-busy", "true");
        let portal = Rc::clone(self);
        spawn_local(async move {
            match source.rows(&portal.window, section).await {
                Ok(items) => {
                    let content = view::section(&portal.document, section, &items);
                    target.replace_children_with_node_1(&content);
                    if let Section::Reports = section {
                        portal.reports.replace(items);
                        portal.show_report(0);
                    }
                }
                Err(_) => portal.show_error(section, &target),
            }
            let _ = target.set_attribute("aria-busy", "false");
        });
    }

    fn show_error(&self, section: Section, target: &Element) {
        let message = view::element(
            &self.document,
            "p",
            "",
            "Data belum bisa dimuat. Periksa koneksi lalu coba lagi.",
        );
        let retry = view::element(&self.document, "button", "retry", "Coba lagi");
        let _ = retry.set_attribute("type", "button");
        let _ = retry.set_attribute("data-retry", section.id());
        target.replace_children_with_node_2(&message, &retry);
    }

    fn show_report(&self, index: usize) {
        if let Some(report) = self.reports.borrow().get(index) {
            view::show_report(&self.document, report);
        }
    }
}

#[wasm_bindgen(start)]
pub fn start() -> Result<(), JsValue> {
    let window = web_sys::window().ok_or_else(|| JsValue::from_str("Browser belum siap"))?;
    let document = window
        .document()
        .ok_or_else(|| JsValue::from_str("Halaman belum siap"))?;
    let portal = Rc::new(Portal {
        window,
        document,
        source: RefCell::new(None),
        reports: RefCell::new(Vec::new()),
    });

    let click_portal = Rc::clone(&portal);
    let click = Closure::<dyn FnMut(Event)>::new(move |event: Event| {
        let Some(button) = event
            .target()
            .and_then(|target| target.dyn_into::<Element>().ok())
        else {
            return;
        };
        let Some(id) = button.get_attribute("data-retry") else {
            return;
        };
        if let Some(section) = SECTIONS.into_iter().find(|section| section.id() == id) {
            let _ = button.set_attribute("disabled", "");
            click_portal.render(section);
        }
    });
    portal
        .document
        .add_event_listener_with_callback("click", click.as_ref().unchecked_ref())?;
    // The document owns these listeners for the lifetime of the page.
    click.forget();

    let change_portal = Rc::clone(&portal);
    let change = Closure::<dyn FnMut(Event)>::new(move |event: Event| {
        let Some(select) = event
            .target()
            .and_then(|target| target.dyn_into::<HtmlSelectElement>().ok())
        else {
            return;
        };
        if select.id() == "report-period"
            && let Ok(index) = select.value().parse()
        {
            change_portal.show_report(index);
        }
    });
    portal
        .document
        .add_event_listener_with_callback("change", change.as_ref().unchecked_ref())?;
    change.forget();
    spawn_local(portal.load());
    Ok(())
}

fn iso_date(timestamp: f64) -> String {
    Date::new(&JsValue::from_f64(timestamp))
        .to_iso_string()
        .into()
}

fn today_wib() -> f64 {
    (Date::now() + WIB).div_euclid(DAY) * DAY - WIB
}

fn demo_rows(section: Section) -> Vec<Value> {
    let mut demo: Value =
        serde_json::from_str(include_str!("demo.json")).expect("demo JSON is valid");
    let mut rows = demo[section.query().0].take();
    match section {
        Section::Schedule => {
            rows[0]["mulai"] = iso_date(today_wib() + 6.0 * DAY + 8.0 * HOUR).into()
        }
        Section::Reports => {
            let date = Date::new(&JsValue::from_f64(Date::now() + WIB));
            let year = date.get_utc_full_year();
            let month = date.get_utc_month() + 1;
            let (previous_year, previous_month) = if month == 1 {
                (year - 1, 12)
            } else {
                (year, month - 1)
            };
            rows[0]["periode"] = format!("{previous_year:04}-{previous_month:02}-01").into();
            rows[0]["terbit"] = format!("{year:04}-{month:02}-01T00:00:00Z").into();
        }
        _ => {}
    }
    serde_json::from_value(rows).expect("demo rows are a list")
}
