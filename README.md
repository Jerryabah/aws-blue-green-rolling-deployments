# AWS Blue-Green and Rolling Deployments

A hands-on cloud engineering project demonstrating zero-downtime application deployments on AWS using blue-green traffic shifting, EC2 Auto Scaling Instance Refresh, lifecycle hooks, warm pools, monitoring, and Infrastructure as Code.

## Project Scenario

Golden Touch Consulting is modernizing the release process for a web application hosted on Amazon EC2.

The existing application has no structured deployment strategy, creating operational risks such as:

- Application downtime during releases
- Users receiving traffic from inconsistent application versions
- New releases reaching production without controlled validation
- Slow and manual rollback procedures
- Unpredictable scaling and instance replacement
- Limited visibility into application and deployment health

This project implements a highly available deployment platform supporting:

- Blue-green deployments
- Weighted traffic shifting
- Rolling infrastructure updates
- Automated application health checks
- Controlled rollback
- Graceful instance termination
- Auto Scaling self-healing
- Pre-initialized capacity using warm pools
- CloudWatch monitoring and alerting
- Infrastructure provisioning with Terraform

## Project Objectives

The completed platform will:

- Maintain application availability during releases
- Run application instances across multiple Availability Zones
- Isolate release candidates from the active production environment
- Validate releases before full production cutover
- Shift traffic gradually between Blue and Green environments
- Provide a fast rollback path
- Replace EC2 instances in controlled batches
- Drain active connections before instance termination
- Reduce scale-out time with pre-initialized instances
- Recover automatically from unhealthy instance failures
- Provision repeatable infrastructure using Terraform

## Current Progress

- [x] Created the Git repository and Python virtual environment
- [x] Built the Flask deployment-status application
- [x] Added Blue environment and application-version metadata
- [x] Added `/health` and `/version` endpoints
- [x] Added environment-variable configuration
- [x] Added automated application tests
- [x] Validated the application using Flask’s development server
- [x] Validated the application using Gunicorn
- [x] Configured Gunicorn threaded workers
- [x] Separated production and development dependencies
- [x] Packaged the application for EC2 deployment
- [x] Created an Amazon Linux 2023 bootstrap script
- [x] Created a hardened Linux `systemd` service
- [ ] Build the AWS networking foundation
- [ ] Create IAM roles and Systems Manager access
- [ ] Create the Application Load Balancer
- [ ] Deploy the Blue environment
- [ ] Deploy the Green environment
- [ ] Configure weighted traffic shifting
- [ ] Perform an Auto Scaling Instance Refresh
- [ ] Configure lifecycle hooks and connection draining
- [ ] Configure an Auto Scaling warm pool
- [ ] Add CloudWatch monitoring and alarms
- [ ] Rebuild the infrastructure with Terraform
- [ ] Perform failure, recovery, and rollback testing
- [ ] Add final architecture diagrams and deployment evidence

## Application

The repository includes a lightweight Flask application designed to make infrastructure deployments easy to identify and validate.

The dashboard displays:

- Application name
- Application version
- Active deployment environment
- EC2 instance ID
- Availability Zone
- Deployment timestamp
- Application health status
- Release message

Environment variables allow the same application codebase to represent different releases, including:

| Release | Environment | Deployment purpose |
|---|---|---|
| v1.0.0 | Blue | Initial production release |
| v2.0.0 | Green | Blue-green release candidate |
| v3.0.0 | Blue | Rolling deployment using Instance Refresh |
| Broken release | Green | Failure detection and rollback testing |

### Application Endpoints

| Endpoint | Purpose |
|---|---|
| `/` | Displays the deployment-status dashboard |
| `/health` | Provides the Application Load Balancer health check |
| `/version` | Returns machine-readable deployment metadata |

Example health-check response:

```json
{
  "environment": "Blue",
  "status": "healthy",
  "timestamp": "2026-07-31 11:10:22 UTC",
  "version": "v1.0.0"
}
```

Example version response:

```json
{
  "application_name": "Golden Touch Deployment Portal",
  "availability_zone": "us-east-1a",
  "deployment_time": "2026-07-31 11:09:34 UTC",
  "environment": "Blue",
  "instance_id": "i-0123456789abcdef0",
  "release_message": "Initial production release",
  "version": "v1.0.0"
}
```

## Local Development

### Prerequisites

- Python 3.10 or newer
- Git
- VS Code or another code editor

### Clone the Repository

```bash
git clone https://github.com/Jerryabah/aws-blue-green-rolling-deployments.git
cd aws-blue-green-rolling-deployments
```

### Create the Virtual Environment

```bash
python3 -m venv .venv
source .venv/bin/activate
```

### Install Development Dependencies

```bash
pip install -r requirements-dev.txt
```

The dependency files are separated by purpose:

- `requirements.txt` contains packages required on EC2.
- `requirements-dev.txt` includes the production packages and pytest.

### Run with Flask

```bash
python application/app.py
```

Open:

```text
http://127.0.0.1:5000
```

### Run with Gunicorn

The EC2 instances run the application with Gunicorn rather than Flask’s development server.

```bash
gunicorn \
  --bind 127.0.0.1:8000 \
  --workers 2 \
  --worker-class gthread \
  --threads 2 \
  --timeout 30 \
  application.app:app
```

Open:

```text
http://127.0.0.1:8000
```

This Gunicorn configuration was locally validated using repeated HTTP requests and remained healthy without worker timeouts.

## Automated Testing

Run the test suite with:

```bash
pytest -v
```

The tests validate:

- Dashboard availability
- Application Load Balancer health-check response
- Deployment metadata
- Environment-variable configuration
- HTTP 404 handling

Current test result:

```text
4 passed
```

## EC2 Deployment Packaging

The project includes an automated bootstrap process for Amazon Linux 2023.

The bootstrap script:

1. Installs Git, curl, Python 3.11, and pip.
2. Creates a dedicated Linux service group.
3. Creates a non-login application service account.
4. Clones the application repository.
5. Creates an isolated Python virtual environment.
6. Installs only the production dependencies.
7. Retrieves EC2 metadata using IMDSv2.
8. Creates the application environment configuration.
9. Installs and enables the `systemd` service.
10. Starts the application.
11. Performs repeated health-check validation.
12. Outputs service logs if application startup fails.

### EC2 File Locations

| Resource | Location |
|---|---|
| Application | `/opt/golden-touch-app` |
| Virtual environment | `/opt/golden-touch-app/.venv` |
| Environment configuration | `/etc/golden-touch-app.env` |
| systemd service | `/etc/systemd/system/golden-touch-app.service` |
| Bootstrap log | `/var/log/golden-touch-bootstrap.log` |

### Linux Service Account

The application runs using the dedicated account:

```text
golden-touch:golden-touch
```

The account does not allow interactive login.

### Application Service

The `systemd` service:

- Starts automatically when the EC2 instance boots
- Runs Gunicorn on port `8000`
- Uses two threaded Gunicorn workers
- Restarts the application after a process failure
- Sends access and error logs to the Linux system journal
- Loads deployment values from an environment file
- Applies basic process-hardening controls

Application logs can be reviewed on EC2 with:

```bash
sudo journalctl -u golden-touch-app.service
```

Service status can be checked with:

```bash
sudo systemctl status golden-touch-app.service
```

The local health endpoint can be tested with:

```bash
curl http://127.0.0.1:8000/health
```

## Planned AWS Architecture

The completed platform will include:

- One VPC spanning two Availability Zones
- Public subnets for the internet-facing Application Load Balancer
- Private application subnets for EC2 instances
- Separate Blue and Green target groups
- Separate Blue and Green Auto Scaling Groups
- Versioned EC2 Launch Templates
- Weighted Application Load Balancer listener rules
- Application Load Balancer health checks
- Auto Scaling Instance Refresh
- Lifecycle hooks
- Target deregistration delay
- Auto Scaling warm pools
- AWS Systems Manager access instead of inbound SSH
- CloudWatch metrics, logs, dashboards, and alarms

The Application Load Balancer will shift traffic through the following deployment stages:

| Stage | Blue traffic | Green traffic |
|---|---:|---:|
| Initial production | 100% | 0% |
| Canary validation | 90% | 10% |
| Expanded validation | 50% | 50% |
| Full cutover | 0% | 100% |
| Emergency rollback | 100% | 0% |

The final architecture diagram will be added after the networking and deployment design is implemented and validated.

## Security Design

The completed implementation will follow these security practices:

- EC2 instances will not accept direct application traffic from the internet.
- Only the Application Load Balancer security group will reach application port `8000`.
- No inbound SSH access will be permitted.
- AWS Systems Manager Session Manager will provide administrative access.
- EC2 permissions will be provided through an IAM instance profile.
- IAM policies will follow least privilege.
- Instance Metadata Service Version 2 will be required.
- Application processes will run as a non-root user.
- Secrets and credentials will not be stored in GitHub.
- Terraform state and variable files will be excluded from version control.
- Application and bootstrap logs will support troubleshooting and auditing.

## Planned Deployment Validation

The project will test and document:

- Blue v1 application availability
- Green v2 release validation
- Weighted Blue-to-Green traffic shifting
- Full production cutover
- Emergency traffic rollback
- EC2 instance termination and replacement
- Application health-check failure
- Auto Scaling self-healing
- Rolling deployment using Instance Refresh
- Failed rolling-deployment rollback
- Graceful connection draining
- Warm-pool scale-out behavior
- Multi-Availability Zone application availability

## Technology Stack

### Implemented

- Python
- Flask
- Gunicorn
- pytest
- Bash
- Git
- GitHub
- Linux `systemd`
- Amazon Linux 2023 deployment automation

### Planned AWS Services

- Amazon EC2
- EC2 Launch Templates
- Amazon EC2 Auto Scaling
- Auto Scaling Instance Refresh
- Auto Scaling lifecycle hooks
- Auto Scaling warm pools
- Application Load Balancer
- Target groups and listener rules
- Amazon VPC
- AWS Identity and Access Management
- AWS Systems Manager
- Amazon CloudWatch
- Amazon EventBridge
- AWS Lambda, if required for lifecycle automation

### Infrastructure as Code

- Terraform
- AWS Provider for Terraform

## Repository Structure

```text
.
├── application/
│   ├── __init__.py
│   ├── app.py
│   ├── static/
│   │   └── style.css
│   └── templates/
│       └── index.html
├── deployment/
│   └── golden-touch-app.service
├── scripts/
│   └── bootstrap-ec2.sh
├── tests/
│   └── test_app.py
├── .gitignore
├── pytest.ini
├── README.md
├── requirements-dev.txt
└── requirements.txt
```

## Project Status

The local application and EC2 deployment packaging are complete.

The next phase is to design and build the AWS networking foundation, security groups, IAM instance role, Application Load Balancer, target groups, Launch Templates, and Blue Auto Scaling Group.

## Author

**Jeremiah Abah**

Cloud Security Engineer | AWS Solutions Architect | DevSecOps

[LinkedIn](https://www.linkedin.com/in/jeremiah-abah/)