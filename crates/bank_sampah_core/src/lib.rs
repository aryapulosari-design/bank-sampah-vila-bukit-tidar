#[cfg(feature = "bridge")]
mod bridge;

fn digits(raw: &str) -> bool {
    !raw.is_empty() && raw.bytes().all(|byte| byte.is_ascii_digit())
}

pub fn normalize_quantity(raw: &str, precision: usize, allow_zero: bool) -> Option<String> {
    let value = raw.trim().replace(',', ".");
    let whole = if let Some((whole, fraction)) = value.split_once('.') {
        if !digits(fraction)
            || fraction.len() > 3
            || fraction.trim_end_matches('0').len() > precision
        {
            return None;
        }
        whole
    } else {
        &value
    };
    if !digits(whole) || whole.len() > 11 {
        return None;
    }
    (allow_zero || value.bytes().any(|byte| matches!(byte, b'1'..=b'9'))).then_some(value)
}

pub fn format_number(raw: &str) -> Option<String> {
    let (whole, fraction) = raw.split_once('.').unwrap_or((raw, ""));
    let unsigned = whole.strip_prefix('-').unwrap_or(whole);
    if !digits(unsigned) || !fraction.bytes().all(|byte| byte.is_ascii_digit()) {
        return None;
    }
    let mut formatted = String::with_capacity(raw.len() + unsigned.len() / 3);
    if whole.starts_with('-') {
        formatted.push('-');
    }
    for (index, digit) in unsigned.chars().enumerate() {
        if index != 0 && (unsigned.len() - index).is_multiple_of(3) {
            formatted.push('.');
        }
        formatted.push(digit);
    }
    let fraction = fraction.trim_end_matches('0');
    if !fraction.is_empty() {
        formatted.push(',');
        formatted.push_str(fraction);
    }
    Some(formatted)
}

pub fn positive_money(raw: &str) -> Option<i128> {
    let value = raw.trim();
    if !digits(value) || value.len() > 16 {
        return None;
    }
    value.parse().ok().filter(|&amount| amount > 0)
}

pub fn milli(raw: &str) -> Option<i64> {
    let normalized = normalize_quantity(raw, 3, true)?;
    let (whole, fraction) = normalized.split_once('.').unwrap_or((&normalized, ""));
    let scale = 10_i64.pow((3 - fraction.len()) as u32);
    Some(whole.parse::<i64>().ok()? * 1000 + fraction.parse::<i64>().unwrap_or(0) * scale)
}

pub fn format_milli(value: i64) -> String {
    let sign = if value < 0 { "-" } else { "" };
    let magnitude = value.unsigned_abs();
    format!("{sign}{}.{:03}", magnitude / 1000, magnitude % 1000)
}

pub fn sale_value(weight: &str, unit_price: &str) -> Option<String> {
    let weight = i128::from(milli(weight)?);
    let unit_price = positive_money(unit_price)?;
    let value = (weight * unit_price + 500) / 1000;
    (value > 0).then(|| value.to_string())
}

pub fn report_csv(rows: &[Vec<String>]) -> String {
    let mut file = String::from('\u{feff}');
    for row in rows {
        for (column, value) in row.iter().enumerate() {
            if column != 0 {
                file.push(',');
            }
            file.push('"');
            let starts_as_formula = matches!(
                value.trim_start().chars().next(),
                Some('=' | '+' | '@' | '-')
            );
            let negative_number =
                value.starts_with('-') && format_number(value).is_some() && !value.ends_with('.');
            if starts_as_formula && !negative_number {
                file.push('\'');
            }
            file.push_str(&value.replace('"', "\"\""));
            file.push('"');
        }
        file.push_str("\r\n");
    }
    file
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn respects_precision_zero_and_exact_rupiah() {
        assert_eq!(
            normalize_quantity(" 2,500 ", 1, false).as_deref(),
            Some("2.500")
        );
        assert_eq!(normalize_quantity("0,001", 2, false), None);
        assert_eq!(normalize_quantity("0", 0, false), None);
        assert_eq!(normalize_quantity("0", 0, true).as_deref(), Some("0"));
        assert_eq!(
            format_number("9999999999999999").as_deref(),
            Some("9.999.999.999.999.999")
        );
        assert_eq!(sale_value("2.001", "500").as_deref(), Some("1001"));
        assert_eq!(sale_value("0.001", "1"), None);
        assert_eq!(format_milli(-500), "-0.500");
    }

    #[test]
    fn preserves_utf8_escaping_and_negative_numbers_in_csv() {
        let data = vec![vec![
            "Kertas \"bersih\"".into(),
            " -Catatan".into(),
            "-0.500".into(),
        ]];
        assert_eq!(
            report_csv(&data),
            "\u{feff}\"Kertas \"\"bersih\"\"\",\"' -Catatan\",\"-0.500\"\r\n"
        );
    }
}
