use bank_sampah_core::format_number;
use js_sys::Date;
use serde_json::Value;
use wasm_bindgen::JsValue;
use web_sys::{Document, Element, Url};

use crate::{Section, WIB};

const MONTHS: [&str; 12] = [
    "Januari",
    "Februari",
    "Maret",
    "April",
    "Mei",
    "Juni",
    "Juli",
    "Agustus",
    "September",
    "Oktober",
    "November",
    "Desember",
];
const WEEKDAYS: [&str; 7] = [
    "Minggu", "Senin", "Selasa", "Rabu", "Kamis", "Jumat", "Sabtu",
];

pub fn element(doc: &Document, tag: &str, class: &str, text: &str) -> Element {
    let node = doc.create_element(tag).expect("valid HTML tag");
    if !class.is_empty() {
        node.set_class_name(class);
    }
    node.set_text_content(Some(text));
    node
}

fn append(parent: &Element, children: &[Element]) {
    for child in children {
        parent.append_child(child).expect("valid HTML tree");
    }
}

fn text(value: &Value) -> &str {
    value.as_str().unwrap_or_default()
}

fn date(raw: &Value) -> Option<Date> {
    let time = Date::parse(text(raw));
    time.is_finite()
        .then(|| Date::new(&JsValue::from_f64(time + WIB)))
}

fn day_label(raw: &Value, with_time: bool) -> String {
    let Some(date) = date(raw) else {
        return "Tanggal belum tersedia".to_owned();
    };
    let mut label = format!(
        "{}, {:02} {} {}",
        WEEKDAYS[date.get_utc_day() as usize],
        date.get_utc_date(),
        MONTHS[date.get_utc_month() as usize],
        date.get_utc_full_year()
    );
    if with_time {
        label.push_str(&format!(
            " · {:02}.{:02} WIB",
            date.get_utc_hours(),
            date.get_utc_minutes()
        ));
    }
    label
}

fn month_label(raw: &Value) -> String {
    date(raw).map_or_else(
        || "Periode belum tersedia".to_owned(),
        |date| {
            format!(
                "{} {}",
                MONTHS[date.get_utc_month() as usize],
                date.get_utc_full_year()
            )
        },
    )
}

fn quantity(value: &Value) -> String {
    match value.as_str() {
        Some(raw) => format_number(raw),
        None => format_number(&value.to_string()),
    }
    .unwrap_or_else(|| "—".to_owned())
}

fn money(value: &Value) -> String {
    let raw = value
        .as_str()
        .map(str::to_owned)
        .unwrap_or_else(|| value.to_string());
    raw.parse::<i64>()
        .ok()
        .and_then(|amount| format_number(&amount.to_string()))
        .map_or_else(|| "—".to_owned(), |amount| format!("Rp{amount}"))
}

pub fn section(doc: &Document, section: Section, items: &[Value]) -> Element {
    if items.is_empty() {
        let message = match section {
            Section::Schedule => {
                "Belum ada jadwal timbang dalam waktu dekat. Periksa kembali setelah pengurus memperbarui jadwal."
            }
            Section::Materials => "Katalog material belum tersedia.",
            Section::Reports => "Belum ada laporan kegiatan yang diterbitkan.",
            Section::News => "Belum ada tautan berita kegiatan.",
        };
        return element(doc, "p", "", message);
    }
    match section {
        Section::Schedule => schedule(doc, items),
        Section::Materials => materials(doc, items),
        Section::Reports => report_shell(doc, items),
        Section::News => news(doc, items),
    }
}

fn schedule(doc: &Document, items: &[Value]) -> Element {
    let list = element(doc, "ul", "schedule-list", "");
    for row in items {
        let (class, label) = match text(&row["status"]) {
            "terjadwal" => ("pill terjadwal", "Terjadwal"),
            "ditunda" => ("pill ditunda", "Ditunda"),
            "selesai" => ("pill selesai", "Selesai"),
            _ => ("pill", "Jadwal"),
        };
        let entry = element(doc, "li", "schedule-entry", "");
        let lead = element(doc, "div", "schedule-lead", "");
        append(
            &lead,
            &[
                element(doc, "h3", "", text(&row["lokasi"])),
                element(doc, "span", class, label),
            ],
        );
        append(
            &entry,
            &[lead, element(doc, "p", "", &day_label(&row["mulai"], true))],
        );
        let contact = text(&row["kontak_resmi"]);
        if !contact.is_empty() {
            append(&entry, &[element(doc, "p", "", contact)]);
        }
        append(&list, &[entry]);
    }
    list
}

fn materials(doc: &Document, items: &[Value]) -> Element {
    let list = element(doc, "ul", "materials-list", "");
    for row in items {
        let entry = element(doc, "li", "", "");
        append(
            &entry,
            &[
                element(doc, "span", "", text(&row["nama"])),
                element(doc, "small", "", text(&row["satuan"])),
            ],
        );
        append(&list, &[entry]);
    }
    list
}

fn report_shell(doc: &Document, items: &[Value]) -> Element {
    let wrapper = element(doc, "div", "", "");
    let head = element(doc, "div", "report-head", "");
    let description = element(doc, "div", "", "");
    let period = element(doc, "h3", "", "");
    period.set_id("report-heading");
    let updated = element(doc, "p", "meta", "");
    updated.set_id("report-updated");
    append(&description, &[period, updated]);
    append(&head, &[description]);
    if items.len() > 1 {
        let label = element(doc, "label", "", "Periode laporan");
        let select = element(doc, "select", "", "");
        select.set_id("report-period");
        for (index, row) in items.iter().enumerate() {
            let option = element(doc, "option", "", &month_label(&row["periode"]));
            let _ = option.set_attribute("value", &index.to_string());
            append(&select, &[option]);
        }
        append(&label, &[select]);
        append(&head, &[label]);
    }
    let figures = element(doc, "div", "", "");
    figures.set_id("report-figures");
    append(&wrapper, &[head, figures]);
    wrapper
}

pub fn show_report(doc: &Document, row: &Value) {
    let heading = doc
        .get_element_by_id("report-heading")
        .expect("report heading exists");
    heading.set_text_content(Some(&month_label(&row["periode"])));
    let updated = doc
        .get_element_by_id("report-updated")
        .expect("report date exists");
    updated.set_text_content(Some(&format!(
        "Terbit {} · Revisi {}",
        day_label(&row["terbit"], false),
        quantity(&row["revisi"])
    )));

    let aggregate = &row["agregat"];
    let setoran = aggregate
        .get("total_setoran")
        .filter(|value| !value.is_null())
        .map_or_else(|| "0".to_owned(), quantity);
    let counters = element(doc, "ul", "numbers", "");
    for (label, value) in [
        ("Setoran tercatat", setoran),
        ("Nilai penjualan", money(&aggregate["nilai_penjualan"])),
        ("Penerimaan penjualan", money(&aggregate["penerimaan"])),
    ] {
        let entry = element(doc, "li", "", "");
        append(
            &entry,
            &[
                element(doc, "span", "", label),
                element(doc, "strong", "", &value),
            ],
        );
        append(&counters, &[entry]);
    }

    let figures = doc
        .get_element_by_id("report-figures")
        .expect("report figures exist");
    figures.replace_children_with_node_1(&counters);
    if let Some(items) = aggregate["material"]
        .as_array()
        .filter(|items| !items.is_empty())
    {
        let list = element(doc, "ul", "report-material", "");
        for item in items {
            let label = format!(
                "{} · {} {}",
                text(&item["nama"]),
                quantity(&item["jumlah"]),
                text(&item["satuan"])
            );
            append(&list, &[element(doc, "li", "", &label)]);
        }
        append(&figures, &[list]);
    }
    let reason = text(&row["alasan_revisi"]);
    if !reason.is_empty() {
        append(&figures, &[element(doc, "p", "meta", reason)]);
    }
}

fn news(doc: &Document, items: &[Value]) -> Element {
    let list = element(doc, "ul", "news-list", "");
    for row in items {
        let Ok(url) = Url::new(text(&row["url"])) else {
            continue;
        };
        if url.protocol() != "https:" || url.hostname() != "rw11merjosari.org" {
            continue;
        }
        let entry = element(doc, "li", "", "");
        let link = element(doc, "a", "", text(&row["judul"]));
        let _ = link.set_attribute("href", &url.href());
        append(
            &entry,
            &[
                link,
                element(doc, "small", "", &day_label(&row["tanggal"], false)),
            ],
        );
        append(&list, &[entry]);
    }
    if !list.has_child_nodes() {
        return element(doc, "p", "", "Belum ada tautan berita kegiatan.");
    }
    list
}

#[cfg(test)]
mod tests {
    use super::money;
    use serde_json::json;

    #[test]
    fn formats_wib_portal_amounts_without_floating_point_rounding() {
        assert_eq!(money(&json!("9999999999999999")), "Rp9.999.999.999.999.999");
        assert_eq!(money(&json!("7.5")), "—");
    }
}
