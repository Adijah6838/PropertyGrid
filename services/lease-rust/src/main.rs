mod validator;

use axum::{
    routing::post,
    Json, Router,
};
use std::net::SocketAddr;
use validator::{LeaseCheckRequest, LeaseCheckResult, validate_lease};

async fn validate_handler(Json(payload): Json<LeaseCheckRequest>) -> Json<LeaseCheckResult> {
    let result = validate_lease(payload);
    Json(result)
}

#[tokio::main]
async fn main() {
    let app = Router::new()
        .route("/api/lease/validate", post(validate_handler));

    let addr = SocketAddr::from(([127, 0, 0, 1], 8093));
    println!("lease_engine listening on {}", addr);

    let listener = tokio::net::TcpListener::bind(addr).await.unwrap();
    axum::serve(listener, app).await.unwrap();
}
