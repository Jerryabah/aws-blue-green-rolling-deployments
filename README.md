# AWS Blue-Green and Rolling Deployments

A hands-on cloud engineering project demonstrating zero-downtime application deployments on AWS using blue-green traffic shifting, EC2 Auto Scaling Instance Refresh, lifecycle hooks, and warm pools.

## Project Scenario

Golden Touch Consulting is modernizing the release process for a web application hosted on Amazon EC2.

The existing application has no structured deployment strategy, creating risks such as downtime, inconsistent application versions, slow rollbacks, and unpredictable instance replacement.

This project implements a highly available deployment platform that supports:

- Blue-green deployments
- Weighted traffic shifting
- Rolling infrastructure updates
- Automated health checks
- Controlled rollback
- Graceful instance termination
- Auto Scaling self-healing
- Pre-initialized capacity using warm pools
- Infrastructure provisioning with Terraform

## Current Progress

- [x] Created the Git repository and Python virtual environment
- [x] Built the Flask deployment-status application
- [x] Added Blue environment and version metadata
- [x] Added `/health` and `/version` endpoints
- [x] Added environment-variable configuration
- [x] Added automated tests
- [ ] Package the application for EC2 deployment
- [ ] Build the AWS networking foundation
- [ ] Deploy the Blue environment
- [ ] Deploy the Green environment
- [ ] Configure weighted traffic shifting
- [ ] Perform an Auto Scaling Instance Refresh
- [ ] Configure lifecycle hooks and connection draining
- [ ] Configure an Auto Scaling warm pool
- [ ] Add CloudWatch monitoring and alarms
- [ ] Rebuild the infrastructure with Terraform
- [ ] Perform failure and rollback testing

## Application

The repository includes a lightweight Flask application designed to make infrastructure deployments easy to identify and validate.

The dashboard displays:

- Application version
- Active deployment environment
- EC2 instance ID
- Availability Zone
- Deployment timestamp
- Application health status

### Application Endpoints

| Endpoint | Purpose |
|---|---|
| `/` | Displays the deployment dashboard |
| `/health` | Provides the Application Load Balancer health check |
| `/version` | Returns machine-readable deployment metadata |

## Local Development

### Prerequisites

- Python 3.10 or newer
- Git
- VS Code or another code editor

### Set Up the Application

Clone the repository and enter the project directory:

```bash
git clone <repository-url>
cd aws-blue-green-rolling-deployments
```

Create and activate a Python virtual environment:

```bash
python3 -m venv .venv
source .venv/bin/activate
```

Install the dependencies:

```bash
pip install -r requirements.txt
```

Run the application:

```bash
python application/app.py
```

Open the application at:

```text
http://127.0.0.1:5000
```

## Automated Testing

Run the test suite with:

```bash
pytest -v
```

The tests validate:

- Dashboard availability
- Load balancer health-check response
- Deployment metadata
- Environment-variable configuration
- HTTP 404 handling

## Technology Stack

- Python
- Flask
- Gunicorn
- pytest
- Amazon EC2
- EC2 Launch Templates
- EC2 Auto Scaling
- Application Load Balancer
- AWS Systems Manager
- Amazon CloudWatch
- Terraform

## Planned AWS Architecture

The completed platform will use an internet-facing Application Load Balancer to distribute traffic between independent Blue and Green target groups.

Each environment will use a versioned Launch Template and an Auto Scaling Group spanning multiple Availability Zones. Weighted listener rules will support controlled traffic shifting and rapid rollback.

The architecture diagram will be added after the networking and deployment design is finalized.

## Repository Structure

```text
.
├── application/
│   ├── app.py
│   ├── static/
│   │   └── style.css
│   └── templates/
│       └── index.html
├── tests/
│   └── test_app.py
├── .gitignore
├── pytest.ini
├── README.md
└── requirements.txt
```

## Author

**Jeremiah Abah**

Cloud Security Engineer | AWS Solutions Architect | DevSecOps

[LinkedIn](https://www.linkedin.com/in/jeremiah-abah/)