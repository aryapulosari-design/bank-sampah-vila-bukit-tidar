use std::{ptr, slice};

use serde::Deserialize;
use serde_json::{Value, json};

use crate::{
    format_milli, format_number, milli, normalize_quantity, positive_money, report_csv, sale_value,
};

const HEADER: usize = size_of::<u32>();
const MAX_MESSAGE: u32 = 16 * 1024 * 1024;

#[derive(Deserialize)]
#[serde(tag = "op", rename_all = "snake_case")]
enum Request {
    Normalize {
        value: String,
        precision: usize,
        allow_zero: bool,
    },
    Format {
        value: String,
    },
    PositiveMoney {
        value: String,
    },
    PaymentFits {
        value: String,
        remaining: String,
    },
    ApplyPayment {
        value: String,
        remaining: String,
        received: String,
    },
    SumMoney {
        values: Vec<String>,
    },
    Milli {
        value: String,
    },
    FormatMilli {
        value: i64,
    },
    SaleValue {
        weight: String,
        price: String,
    },
    ReportCsv {
        report: Value,
    },
}

fn payment(value: &str, remaining: &str) -> Option<(i128, i128)> {
    let amount = positive_money(value)?;
    let left = remaining.parse::<i128>().ok()?.checked_sub(amount)?;
    (left >= 0).then_some((amount, left))
}

fn csv(report: &Value) -> String {
    fn text(value: &Value) -> String {
        match value {
            Value::Null => String::new(),
            Value::String(text) => text.clone(),
            _ => value.to_string(),
        }
    }

    let aggregate = &report["agregat"];
    let mut rows = vec![
        vec!["Periode".into(), text(&report["periode"])],
        vec!["Total setoran".into(), text(&aggregate["total_setoran"])],
        vec![
            "Nilai penjualan (Rp)".into(),
            text(&aggregate["nilai_penjualan"]),
        ],
        vec!["Penerimaan (Rp)".into(), text(&aggregate["penerimaan"])],
        vec!["Material".into(), "Satuan".into(), "Setoran".into()],
    ];
    for item in aggregate["material"].as_array().into_iter().flatten() {
        rows.push(
            ["nama", "satuan", "jumlah"]
                .map(|key| text(&item[key]))
                .to_vec(),
        );
    }
    if let Some(stock) = aggregate["stok"].as_array() {
        rows.push(
            [
                "Material",
                "Satuan",
                "Stok awal periode",
                "Stok akhir periode",
            ]
            .map(String::from)
            .to_vec(),
        );
        for item in stock {
            rows.push(
                ["nama", "satuan", "awal", "akhir"]
                    .map(|key| text(&item[key]))
                    .to_vec(),
            );
        }
    }
    report_csv(&rows)
}

fn execute(request: Request) -> Value {
    match request {
        Request::Normalize {
            value,
            precision,
            allow_zero,
        } => json!(normalize_quantity(&value, precision, allow_zero)),
        Request::Format { value } => {
            json!(format_number(if value.is_empty() { "0" } else { &value }).unwrap_or(value))
        }
        Request::PositiveMoney { value } => json!(positive_money(&value).is_some()),
        Request::PaymentFits { value, remaining } => json!(payment(&value, &remaining).is_some()),
        Request::ApplyPayment {
            value,
            remaining,
            received,
        } => {
            let Some((amount, left)) = payment(&value, &remaining) else {
                return Value::Null;
            };
            let Some(total) = received
                .parse::<i128>()
                .ok()
                .and_then(|total| total.checked_add(amount))
            else {
                return Value::Null;
            };
            json!({ "nominal": amount.to_string(), "received": total.to_string(), "remaining": left.to_string() })
        }
        Request::SumMoney { values } => json!(
            values
                .iter()
                .try_fold(0_i128, |sum, value| {
                    sum.checked_add(value.parse::<i128>().ok()?)
                })
                .map(|total| total.to_string())
        ),
        Request::Milli { value } => json!(milli(&value)),
        Request::FormatMilli { value } => json!(format_milli(value)),
        Request::SaleValue { weight, price } => {
            json!(
                positive_money(&price)
                    .zip(sale_value(&weight, &price))
                    .map(|(amount, total)| {
                        json!({ "price": amount.to_string(), "total": total })
                    })
            )
        }
        Request::ReportCsv { report } => json!(csv(&report)),
    }
}

// The Flutter adapters share this layout: a four-byte little-endian length followed by UTF-8.
#[unsafe(no_mangle)]
pub extern "C" fn bank_core_alloc(length: u32) -> *mut u8 {
    if length > MAX_MESSAGE {
        return ptr::null_mut();
    }
    let mut buffer = vec![0; HEADER + length as usize].into_boxed_slice();
    buffer[..HEADER].copy_from_slice(&length.to_le_bytes());
    Box::into_raw(buffer).cast()
}

/// # Safety
/// Read only the live allocation returned by this module. The length header stays unchanged.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn bank_core_run(input: *const u8) -> *mut u8 {
    let length = u32::from_le(unsafe { input.cast::<u32>().read_unaligned() }) as usize;
    let bytes = unsafe { slice::from_raw_parts(input.add(HEADER), length) };
    let Ok(request) = serde_json::from_slice(bytes) else {
        return ptr::null_mut();
    };
    let result = execute(request).to_string();
    let Ok(length) = u32::try_from(result.len()) else {
        return ptr::null_mut();
    };
    let output = bank_core_alloc(length);
    if !output.is_null() {
        unsafe { ptr::copy_nonoverlapping(result.as_ptr(), output.add(HEADER), length as usize) };
    }
    output
}

/// # Safety
/// Free a live allocation from this module exactly once. The length header stays unchanged.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn bank_core_free(buffer: *mut u8) {
    let length = u32::from_le(unsafe { buffer.cast::<u32>().read_unaligned() }) as usize;
    unsafe {
        drop(Box::from_raw(ptr::slice_from_raw_parts_mut(
            buffer,
            HEADER + length,
        )))
    };
}
