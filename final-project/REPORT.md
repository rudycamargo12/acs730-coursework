# ACS730 Final Project
## Cloud Infrastructure Health Dashboard

**Author:** Rudy Ernesto Camargo Penaranda
**Institution:** Seneca Polytechnic
**Course:** ACS730 - Cloud Automation and Control Systems
**Date:** December 2026

## Demo video

[ACS730 Final Project - Demo Video](https://drive.google.com/file/d/1reiS5TEZf3-TgXE3A8bqaXDx503tKhDw/view)

The recorded demonstration includes a real application change, pull request validation, automated deployment, transient API error recovery, live CloudWatch monitoring, and architectural trade-offs.

### Live Demonstration Results

During the recorded demonstration, a real dashboard update triggered the automated deployment pipeline. A transient HTTP 502 error interrupted the initial API verification.

The deployment script was improved with bounded retry logic for the health and API endpoint checks. The correction passed all 11 executed CI checks and was merged through Pull Request #27.

| Item | Result |
|---|---|
| Corrective pull request | [PR #27](https://github.com/rudycamargo12/acs730-coursework/pull/27) |
| Deployment | [Run 49883110575](https://github.com/rudycamargo12/acs730-coursework/actions/runs/49883110575) |
| Deployment commit | `e036dfb` |
| Deployment duration | 3 minutes 55 seconds |
| Final pipeline result | Success |
| Evidence | `evidence/demo-deployment/` |

The successful corrective deployment demonstrates recovery from a transient verification failure without requiring manual infrastructure changes.

## 1. Executive Summary

This project implements a two-service cloud application integrating Infrastructure as Code (IaC), configuration management, container orchestration, continuous integration and deployment (CI/CD), security validation, and application health monitoring.

The application consists of an Nginx web frontend running on Amazon EC2 and a containerized Python Flask REST API running on Kubernetes.

Three logically separated deployment environments were configured: Development, Staging, and Production.

The automated deployment was successfully executed through GitHub Actions using a self-hosted runner and an AWS EC2 instance profile, without requiring long-lived AWS credentials for the final project pipeline.

## 2. Architecture Overview

The architecture integrates the following technologies:

| Technology | Purpose |
|---|---|
| Amazon EC2 | Frontend hosting and deployment workstation |
| Terraform | Infrastructure provisioning |
| Amazon S3 | Remote Terraform state and Ansible file transfer |
| Ansible | Automated configuration management |
| AWS Systems Manager | Remote instance management |
| Nginx | Web frontend and reverse proxy |
| Python Flask | Backend REST API |
| Gunicorn | Application server |
| Docker | Application containerization |
| Kubernetes (Kind) | Container orchestration |
| GitHub Actions | CI/CD automation |
| AWS IAM | AWS authentication |
| Kubernetes RBAC | Deployment authorization |
| Amazon CloudWatch | Application monitoring |
| tfsec | Infrastructure security scanning |
| Gitleaks | Secret detection |

### Application Architecture

Each environment contains an EC2 instance running an Nginx frontend and a Kubernetes namespace containing two backend API replicas.

Frontend-to-backend communication uses private network connectivity through dedicated TCP proxies and Kubernetes NodePort services.

The frontend displays application health, environment, version, backend hostname, service name, and timestamp. The dashboard automatically refreshes every five seconds.


### Architecture Diagram

```mermaid
flowchart TD
    GitHub --> CI[CI and tfsec]
    CI --> Main[Protected Main]
    Main --> Runner[EC2 Runner]
    Runner --> Terraform
    Runner --> Ansible
    Runner --> Docker
    Runner --> IAM[Instance Profile]
    Terraform --> S3[Remote State]
    Terraform --> EC2[Nginx Frontends]
    Ansible --> SSM
    SSM --> EC2
    Docker --> K8S[Kind Kubernetes]
    EC2 --> Proxy[Private TCP Proxies]
    Proxy --> K8S
    K8S --> Dev[Dev - 2 Pods]
    K8S --> Staging[Staging - 2 Pods]
    K8S --> Prod[Prod - 2 Pods]
    Monitor[Health Monitor] --> EC2
    Monitor --> CloudWatch
```

## 3. Infrastructure as Code — Terraform

Terraform provisions the infrastructure using a reusable frontend module shared across all three environments.

Each environment has independent Terraform state, resource tags, security groups, and an EC2 frontend instance.

| Environment | EC2 Instance | Backend Port | Kubernetes NodePort |
|---|---|---:|---:|
| Development | t3.micro | 18081 | 30081 |
| Staging | t3.micro | 18082 | 30082 |
| Production | t3.micro | 18083 | 30083 |

Terraform state is stored in an encrypted and versioned Amazon S3 bucket with public access blocked. State locking is implemented using the S3 backend lockfile mechanism.

Infrastructure security controls include:

- Encrypted EBS volumes.
- IMDSv2 enforcement.
- Restricted frontend ingress.
- Environment-specific backend access rules.
- AWS instance profile authentication.
- Independent Terraform state for each environment.

The automated deployment confirmed that all three environments matched their Terraform configurations.

| Environment | Added | Changed | Destroyed |
|---|---:|---:|---:|
| Development | 0 | 0 | 0 |
| Staging | 0 | 0 | 0 |
| Production | 0 | 0 | 0 |

These results demonstrate infrastructure consistency and repeatability.

## 4. Configuration Management — Ansible

Ansible configures the EC2 frontend instances using a reusable role and the `amazon.aws.aws_ec2` dynamic inventory plugin.

Instances are automatically discovered using project, role, and environment tags, eliminating the need for manually maintained inventory files.

AWS Systems Manager provides remote connectivity without requiring inbound SSH access to the frontend instances.

The Ansible role performs the following operations:

1. Installs Nginx.
2. Configures the reverse proxy.
3. Deploys the application dashboard using a Jinja2 template.
4. Enables and starts the Nginx service.
5. Reloads Nginx when configuration changes occur.

### Idempotency Results

| Environment | First Run Changes | Second Run Changes |
|---|---:|---:|
| Development | 5 | 0 |
| Staging | 5 | 0 |
| Production | 5 | 0 |

The automated deployment also reported zero configuration changes, zero unreachable hosts, and zero failed tasks in all three environments.

These results demonstrate that the Ansible configuration is idempotent.

## 5. Containerization and Kubernetes

The backend application extends the containerization concepts introduced in Week 4 of the course.

The application uses Python Flask and Gunicorn inside a Docker container.

### Application Endpoints

| Endpoint | Purpose |
|---|---|
| `/` | Application information |
| `/healthz` | Liveness verification |
| `/readyz` | Readiness verification |
| `/api/status` | Application health and metadata |

Kubernetes manages the backend application using three separate namespaces:

- `final-project-dev`
- `final-project-staging`
- `final-project-prod`

Each environment contains two backend replicas.

The Kubernetes deployments implement:

- Rolling updates.
- Liveness and readiness probes.
- CPU and memory resource requests and limits.
- Non-root container execution.
- Disabled privilege escalation.
- Restricted Linux capabilities.
- Namespace-specific RBAC permissions.

The existing Kind Kubernetes cluster was reused to reduce infrastructure costs and preserve previous coursework.

### Kubernetes Deployment Results

| Environment | Desired Replicas | Ready Replicas | Restarts |
|---|---:|---:|---:|
| Development | 2 | 2 | 0 |
| Staging | 2 | 2 | 0 |
| Production | 2 | 2 | 0 |
| Total | 6 | 6 | 0 |

All six application replicas were successfully updated and verified after the automated deployment.

## 6. Continuous Integration and Continuous Deployment

GitHub Actions implements separate Continuous Integration and Continuous Deployment workflows.

### 6.1 Continuous Integration

The CI workflow performs:

- Python unit testing.
- Docker image build validation.
- Terraform formatting and validation.
- Ansible syntax validation.
- Deployment script validation.
- Python script syntax validation.

The application successfully passed all five Python unit tests.

### 6.2 Continuous Deployment

Changes merged into the main branch affecting the final project automatically trigger the deployment workflow.

The deployment pipeline performs the following operations:

1. Repository checkout and runner verification.
2. AWS instance profile authentication.
3. Terraform security scanning.
4. Docker image creation.
5. Container image loading into Kind.
6. Terraform initialization, planning, and application.
7. Ansible configuration management.
8. Kubernetes rolling updates.
9. Application health verification.
10. CloudWatch alarm status verification.
11. Deployment evidence collection.

The deployment script rejects Terraform plans containing resource deletion or replacement actions to prevent unintended infrastructure destruction.

### 6.3 Authentication

The self-hosted runner uses the EC2 LabRole instance profile to obtain temporary AWS credentials.

This approach eliminates the requirement to store long-lived AWS access keys in GitHub Secrets for the final project deployment.

Kubernetes authentication is implemented separately using temporary service account tokens and namespace-specific RBAC permissions.

The workstation's administrative Kubernetes configuration is used to generate these temporary credentials.

### 6.4 Verified Pipeline Results

| Verification | Result |
|---|---|
| Pull Request | #24 |
| Deployment Run | 49711404572 |
| Deployment Commit | 924f58d |
| Trigger | Automatic push to main after merge |
| Execution Time | 3 minutes 46 seconds |
| Python Unit Tests | 5/5 Passed |
| Development Deployment | Successful |
| Staging Deployment | Successful |
| Production Deployment | Successful |
| Overall Result | SUCCESS |

**Continuous Integration:**

https://github.com/rudycamargo12/acs730-coursework/actions/runs/49710579208

**Continuous Deployment:**

https://github.com/rudycamargo12/acs730-coursework/actions/runs/49711404572

**Pull Request:**

https://github.com/rudycamargo12/acs730-coursework/pull/24

## 7. Monitoring and Observability — Amazon CloudWatch

Amazon CloudWatch monitors actual application availability using a custom application health metric.

| Parameter | Configuration |
|---|---|
| Namespace | ACS730/FinalProject |
| Metric | ApplicationHealthy |
| Dimension | Environment |
| Healthy Value | 1 |
| Unhealthy Value | 0 |
| Collection Interval | 60 seconds |
| Evaluation Periods | 2 |
| Alarm Threshold | Less than 1 |
| Missing Data | Treated as breaching |

A Python monitoring script dynamically discovers frontend instances and verifies the dashboard and backend API responses.

A systemd timer automatically executes the monitoring script every minute and publishes the results to CloudWatch.

Each environment has a dedicated CloudWatch alarm.

### Monitoring Results

| Environment | Application Status | CloudWatch Alarm |
|---|---|---|
| Development | Healthy | OK |
| Staging | Healthy | OK |
| Production | Healthy | OK |

This monitoring approach provides application-level observability rather than relying exclusively on infrastructure metrics such as CPU utilization.

Alarm states and metric publication were successfully verified. Deliberate failure injection and notification delivery were not tested.

## 8. Security and Policy Enforcement

Security controls are integrated throughout the development and deployment lifecycle.

The protected main branch requires successful Terraform validation and tfsec security checks before changes can be merged.

The required branch protection checks include:

- Validate Terraform (dev).
- Validate Terraform (staging).
- Validate Terraform (prod).
- tfsec (HIGH and above).

Additional security controls include:

- Gitleaks secret scanning.
- Temporary AWS instance profile credentials.
- Kubernetes RBAC.
- Temporary Kubernetes service account tokens.
- Restricted network access.
- Encrypted Terraform state.
- Encrypted EBS storage.
- Non-root application containers.
- Infrastructure deletion protection during automated deployment.

The final Terraform security scan reported zero HIGH or CRITICAL findings under the configured policy and documented suppressions.

The evidence security scan initially detected seven false positives associated with the deployment commit SHA.

After abbreviating the known SHA references, Gitleaks reported zero findings. Original deployment logs were preserved separately.

## 9. Architectural Decision and Trade-offs

### Selected Approach

The main architectural decision was to use the self-hosted EC2 runner and its AWS instance profile for both Terraform and Kubernetes deployment orchestration.

An alternative approach was to use GitHub-hosted runners with periodically refreshed AWS Academy session credentials for Terraform deployment.

The selected approach provides the following advantages:

- Reduced credential management overhead.
- No long-lived AWS credentials required by the final project workflow.
- Direct access to the existing Kubernetes cluster.
- Private connectivity to frontend instances.
- Centralized deployment orchestration.
- Reduced infrastructure costs.

### Trade-offs and Limitations

The selected architecture also introduces important limitations:

- The workstation represents a shared point of failure.
- Deployment capacity depends on workstation resources.
- All three environments share a single Kubernetes cluster.
- The AWS Academy LabRole has broader permissions than a dedicated production deployment role.
- Docker and administrative Kubernetes access increase the runner's effective privileges.
- A public GitHub repository increases self-hosted runner security exposure.

The runner is therefore activated during controlled deployments and remains offline between deployment sessions.

This reduces exposure but does not provide complete isolation or eliminate the risks associated with executing untrusted workflows.

For a production environment, isolated ephemeral runners, dedicated IAM roles, and independent Kubernetes clusters would provide stronger security and availability.

## 10. Final Validation Results

| Component | Development | Staging | Production |
|---|---|---|---|
| Terraform | No changes | No changes | No changes |
| Ansible | changed=0 | changed=0 | changed=0 |
| Kubernetes | 2/2 Ready | 2/2 Ready | 2/2 Ready |
| Application | Healthy | Healthy | Healthy |
| Application Version | 924f58d | 924f58d | 924f58d |
| Pod Restarts | 0 | 0 | 0 |
| CloudWatch | OK | OK | OK |

Additional verification confirmed:

- Successful automated deployment.
- Successful Kubernetes rolling updates.
- Five successful Python unit tests.
- Zero remaining Gitleaks findings in the prepared evidence.
- Preservation of previous coursework.
- Lab 7 deployment remained operational with two ready replicas.
- Self-hosted runner disconnected after deployment.

## 11. Project Evidence

The evidence directory contains implementation logs, validation results, deployment artifacts, security reports, and application screenshots.

| Evidence File | Description |
|---|---|
| `dev-dashboard.jpg` | Application dashboard screenshot |
| `terraform-dev-apply.txt` | Development infrastructure deployment |
| `terraform-staging-prod-apply.txt` | Staging and production infrastructure deployment |
| `terraform-remote-backend.txt` | Remote Terraform state verification |
| `ansible-dev-run1.txt` | Initial Ansible configuration |
| `ansible-dev-run2.txt` | Development idempotency verification |
| `ansible-staging-run2.txt` | Staging idempotency verification |
| `ansible-prod-run2.txt` | Production idempotency verification |
| `kubernetes-multi-environment.txt` | Kubernetes environment verification |
| `kubernetes-rbac-validation.txt` | Kubernetes authorization validation |
| `kubernetes-authentication.txt` | Temporary authentication verification |
| `cloudwatch-alarm-deployment.txt` | CloudWatch alarm configuration |
| `cloudwatch-automated-monitoring.txt` | Automated metric publication |
| `github-branch-protection.json` | Required branch protection checks |
| `github-ci-results.json` | Continuous Integration results |
| `github-pr-checks.txt` | Pull request validation |
| `github-security-gate.txt` | Security policy validation |
| `github-deployment-results.json` | Automated deployment results |
| `automated-deployment/final-project-deployment.log` | Complete deployment execution log |
| `post-deployment-validation.txt` | Final application and infrastructure verification |

### Application Screenshot

![Development Dashboard](evidence/dev-dashboard.jpg)

## 12. Future Improvements

For a production implementation, the following improvements would be considered:

- Replace Kind with Amazon Elastic Kubernetes Service (EKS).
- Separate environments into independent clusters or AWS accounts.
- Implement isolated and ephemeral deployment runners.
- Introduce dedicated least-privilege IAM roles.
- Store container images in Amazon Elastic Container Registry (ECR).
- Implement automated rollback mechanisms.
- Introduce production deployment approvals.
- Replace static proxy target addresses with dynamic service discovery.
- Configure CloudWatch alarm notifications.
- Test monitoring through controlled failure scenarios.
- Implement HTTPS and managed certificates.
- Improve infrastructure availability and disaster recovery.
- Introduce GitOps-based application deployment.

These improvements would provide stronger scalability, security, availability, and operational reliability.

## 13. Course Retrospective

This project integrates the main concepts introduced throughout the ACS730 course, including Terraform modules, CI/CD pipelines, configuration management, containerization, Kubernetes, monitoring, and security policy enforcement.

The Week 8 configuration management concepts were particularly valuable because they demonstrated how Ansible complements Terraform by configuring operating systems and applications after infrastructure provisioning.

Terraform defines the infrastructure, Ansible configures the frontend instances, and Kubernetes manages the backend application lifecycle.

Integrating these technologies through GitHub Actions creates a repeatable deployment process with measurable validation results.

The project also demonstrated the importance of infrastructure idempotency, temporary credentials, automated security checks, and application-level monitoring.

My next learning objective would be to implement a similar architecture using managed Kubernetes, dedicated IAM roles, isolated deployment runners, and GitOps-based application delivery.

## 14. Resource Cleanup

After recording the demonstration, the final project infrastructure will be removed using Terraform and project-specific cleanup procedures.

The cleanup will include:

- Development, staging, and production EC2 frontend instances.
- Project-specific security groups and access rules.
- CloudWatch alarms.
- Automated health monitoring services.
- Project-specific Kubernetes resources.
- Project-specific container images.
- Project-specific S3 storage resources, after preserving any required state and evidence.

The existing workstation, runner installation, Kubernetes cluster, and previous coursework will be preserved.

Cleanup completion will be verified separately.

## 15. Conclusion

The ACS730 Final Project successfully demonstrates an automated multi-environment cloud deployment integrating Terraform, Ansible, Docker, Kubernetes, GitHub Actions, AWS IAM, CloudWatch, and security validation.

The automated deployment completed successfully across Development, Staging, and Production in 3 minutes and 46 seconds.

All six Kubernetes application replicas were ready, all application health checks passed, and all three CloudWatch alarms reported an OK state.

Terraform and Ansible demonstrated infrastructure consistency and configuration idempotency, while the CI/CD pipeline provided automated application delivery and security validation.

The implementation demonstrates the practical integration of modern DevOps technologies within the constraints of the AWS Academy laboratory environment.
