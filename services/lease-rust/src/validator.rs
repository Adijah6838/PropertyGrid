use serde::{Deserialize, Serialize};
use chrono::{NaiveDate, Duration};

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct LeaseCheckRequest {
    pub start_date: String,
    pub end_date: String,
    pub monthly_rent: f64,
    pub is_tenant_flagged: bool,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct LeaseCheckResult {
    pub is_valid: bool,
    pub notice_deadline: Option<String>,
    pub is_eligible_for_renewal: bool,
    pub errors: Vec<String>,
}

pub fn validate_lease(req: LeaseCheckRequest) -> LeaseCheckResult {
    let mut errors = Vec::new();
    let mut notice_deadline = None;
    let mut is_eligible_for_renewal = true;

    let start = NaiveDate::parse_from_str(&req.start_date, "%Y-%m-%d");
    let end = NaiveDate::parse_from_str(&req.end_date, "%Y-%m-%d");

    match (start, end) {
        (Ok(s), Ok(e)) => {
            if e <= s {
                errors.push("End date must be after start date.".to_string());
            } else {
                let notice = e - Duration::days(30);
                notice_deadline = Some(notice.format("%Y-%m-%d").to_string());
            }

            if req.monthly_rent <= 0.0 {
                errors.push("Monthly rent must be greater than zero.".to_string());
            }

            if req.is_tenant_flagged {
                is_eligible_for_renewal = false;
            }
            
            if !errors.is_empty() {
                is_eligible_for_renewal = false;
            }
        }
        _ => {
            errors.push("Invalid date format. Use YYYY-MM-DD.".to_string());
            is_eligible_for_renewal = false;
        }
    }

    LeaseCheckResult {
        is_valid: errors.is_empty(),
        notice_deadline,
        is_eligible_for_renewal,
        errors,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_valid_lease() {
        let req = LeaseCheckRequest {
            start_date: "2026-01-01".to_string(),
            end_date: "2027-01-01".to_string(),
            monthly_rent: 1500.0,
            is_tenant_flagged: false,
        };
        let res = validate_lease(req);
        assert!(res.is_valid);
        assert!(res.is_eligible_for_renewal);
        assert_eq!(res.notice_deadline.unwrap(), "2026-12-02");
    }

    #[test]
    fn test_invalid_dates() {
        let req = LeaseCheckRequest {
            start_date: "2027-01-01".to_string(),
            end_date: "2026-01-01".to_string(),
            monthly_rent: 1500.0,
            is_tenant_flagged: false,
        };
        let res = validate_lease(req);
        assert!(!res.is_valid);
        assert!(!res.is_eligible_for_renewal);
        assert_eq!(res.errors[0], "End date must be after start date.");
    }

    #[test]
    fn test_flagged_tenant() {
        let req = LeaseCheckRequest {
            start_date: "2026-01-01".to_string(),
            end_date: "2027-01-01".to_string(),
            monthly_rent: 1500.0,
            is_tenant_flagged: true,
        };
        let res = validate_lease(req);
        assert!(res.is_valid);
        assert!(!res.is_eligible_for_renewal);
    }
}
