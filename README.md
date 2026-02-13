# Banking App

Cross‑platform banking demo with a Flutter UI and a .NET 10 Web API backed by SQL Server.

## Features

- Dashboard summary (balances, income/expense, upcoming bills)
- Accounts and cards
- Beneficiaries
- Transfers and bill payments
- Transactions list
- Operations dashboard for monitoring and API testing

## Tech Stack

- **Frontend**: Flutter (Dart)
- **Backend**: .NET 10 Web API
- **Database**: SQL Server + EF Core

## Prerequisites

- Flutter SDK (stable)
- .NET 10 SDK
- SQL Server (LocalDB or full SQL Server)
- Android Studio (for emulator)

## Backend Setup

1. Go to backend:
   ```bash
   cd backend/BankingApi
   ```

2. Update the connection string in:
   - `backend/BankingApi/appsettings.json`
   - or `backend/BankingApi/appsettings.Development.json`

3. Run the API:
   ```bash
   dotnet run
   ```

The API listens on:
- `http://localhost:5208`
- `https://localhost:7016`

The app auto‑migrates and seeds the database on startup.

## Operations Dashboard

After starting the backend, open:

- `http://localhost:5208/ops`
- `http://localhost:5208/ops/health`

The ops page shows:
- Server health + DB connectivity
- Quick API tests (GET/POST)
- Request samples for operations

## Frontend Setup

1. Install dependencies:
   ```bash
   flutter pub get
   ```

2. Run on emulator:
   ```bash
   flutter run -d emulator-5554
   ```

The app automatically uses:
- `http://10.0.2.2:5208` on Android emulator
- `http://localhost:5208` on web/desktop

To override the API base URL:
```bash
flutter run --dart-define=API_BASE_URL=http://<your-pc-ip>:5208
```

## API Endpoints

### GET
- `/api/users/1/dashboard`
- `/api/users/1/accounts`
- `/api/users/1/cards`
- `/api/users/1/beneficiaries`
- `/api/users/1/bills`
- `/api/services`
- `/api/transactions?userId=1&page=1&pageSize=10`

### POST
- `/api/transfers`
- `/api/bills/{id}/pay`
- `/api/beneficiaries`

### Sample payloads

```json
{
  "userId": 1,
  "fromAccountId": 1,
  "beneficiaryId": 1,
  "amount": 150.00,
  "note": "تحويل سريع"
}
```

```json
{
  "userId": 1
}
```

```json
{
  "userId": 1,
  "name": "محمد علي",
  "bankName": "الراجحي",
  "accountNumber": "SA23 0000 0000 0000 9988",
  "color": "#0A7F5A"
}
```

## Project Structure

```
lib/main.dart                 # Flutter UI (single file)
backend/BankingApi            # .NET Web API
backend/BankingApi/wwwroot    # Ops dashboard (ops.html)
```

## Docker Deployment

### Prerequisites

- Docker and Docker Compose installed
- Docker Desktop (for Windows/Mac) or Docker Engine (for Linux)

### Quick Start

1. Clone the repository and navigate to the project root
2. Copy environment file:
   ```bash
   cp .env.example .env
   ```
3. Start all services:
   ```bash
   make up
   # or
   docker-compose up -d
   ```

### Services

The Docker setup includes:
- **Frontend**: Flutter web app on http://localhost:3000
- **Backend**: .NET API on http://localhost:5208
- **Database**: SQL Server on localhost:1433
- **Operations Dashboard**: http://localhost:5208/ops

### Useful Commands

```bash
# View logs
make logs

# Stop services
make down

# Run tests
make test

# Check service health
make health

# Database backup
make db-backup

# Clean up everything
make clean
```

### Production Deployment

For production deployment:

```bash
# Build and start production services
make build-prod
make up-prod
```

## CI/CD

The project includes GitHub Actions workflows for:

- **CI Pipeline**: Automated testing on push/PR
- **Docker Build**: Multi-arch Docker image builds
- **Security Scanning**: Vulnerability scanning with Trivy
- **Automated Deployment**: Staging and production deployments

### Workflow Triggers

- Push to `main` or `develop` branches
- Pull requests to `main` or `develop` branches
- Daily security scans

### Environment Variables

Set these in your GitHub repository settings:

- `SQLSERVER_SA_PASSWORD`: Database password
- `JWT_SECRET_KEY`: JWT signing key
- `REGISTRY`: Container registry (default: ghcr.io)

## Notes

- If `/ops` returns 404, restart the backend so it picks up the new routes.
- For physical Android devices, use your PC IP instead of `localhost`.
- Docker containers include health checks and automatic restarts.
- Database data persists in Docker volumes.
