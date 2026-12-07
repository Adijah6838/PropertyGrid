# PropertyGrid 🏢

A full-stack property management platform for tracking leases, tenant accounts, maintenance requests, and generating operational reports. Built with a polyglot microservice architecture.

## 🏗 Architecture

The system is split into 4 services, communicating via REST and a shared PostgreSQL database.

```text
[ React Frontend ] (Vite + TypeScript + Tailwind)
       │
       ├──► [ Python Reporting API ] (FastAPI, Port 8095) ──► [ PostgreSQL ]
       │
       ├──► [ Rust Lease Engine ] (Axum, Port 8093)
       │
       └──► [ Go Maintenance Service ] (net/http, Port 8094) ──► [ PostgreSQL ]