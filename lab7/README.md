# ACS730 Lab 7 - Kubernetes and CI/CD

## Installed Tools

| Tool | Version |
|---|---|
| kubectl | v1.32.2 |
| kind | v0.27.0 |
| Kubernetes | v1.32.2 |
| Docker | 25.0.14 |
| GitHub Actions Runner | 2.339.0 |
| kubeconform | v0.6.7 |

## Architecture

The Week 4 Flask application runs inside a single-node kind
Kubernetes cluster hosted on the EC2 workstation.

The application uses two replicas, a ConfigMap, a demonstration
Secret, readiness and liveness probes, resource requests and limits,
and a NodePort Service.

## Why kind Instead of Amazon EKS?

Although eks:CreateCluster is permitted in the lab environment,
an EKS standard-support control plane costs approximately $0.10
per hour, or $73 per month based on 730 hours, excluding worker
nodes and other resources.

This exceeds the $50 lab budget. Using kind avoids the additional
EKS control-plane charge and reuses the existing EC2 workstation.

The existing t3.medium workstation was retained instead of
resizing to t3.large. Kubernetes was successfully deployed
using the available resources.

## Container Images

The Docker host and the kind node use separate image stores.
Images built on the workstation must be imported into kind
using kind load docker-image before Kubernetes can use them.

## Labels and Selectors

The Deployment assigns the label app: lab7-web to its Pods.
The Service uses the same label to select its backend Pods.

A selector mismatch results in missing Service endpoints,
preventing traffic from reaching the application.

## Scaling and Self-Healing

The Deployment was scaled from two replicas to three and
then back to two.

Deleting a Pod demonstrated that the Deployment controller
automatically creates a replacement to maintain the desired
replica count.

## Troubleshooting

An invalid readiness probe caused a Pod to remain unready.
kubectl describe, kubectl logs and kubectl rollout status
were used to identify the problem.

Restoring the correct readiness probe recovered the Deployment.

## CI/CD

The CI workflow uses a GitHub-hosted runner and kubeconform
to validate Kubernetes manifests on pull requests.

The deployment workflow uses a self-hosted runner installed
as a systemd service on the EC2 workstation.

A GitHub-hosted runner cannot directly access the local kind
API because it is bound to the workstation loopback interface.

The deployment workflow builds the Week 4 application image,
loads it into kind, updates the Deployment and verifies
the rollout and HTTP health endpoint.

## Kubernetes RBAC

The lab7-deployer ServiceAccount uses a namespace-scoped
Role and RoleBinding.

It can inspect Pods and update Deployments in lab7 but cannot
directly read Secrets, delete Deployments or modify other
namespaces.

The restricted kubeconfig is stored outside the repository
with file permissions set to 600 and a temporary token.

## Self-Hosted Runner Security

A public repository creates security risks because untrusted
workflow code could access the workstation, Docker and
AWS instance-profile credentials.

The deployment workflow runs only on main and never on
pull_request events. Pull request validation uses a
GitHub-hosted runner.

Additional controls include restricted workflow permissions,
a dedicated runner label, disabled checkout credential
persistence and namespace-scoped Kubernetes RBAC.

These controls reduce risk but do not provide complete host
isolation. Docker access and compromised trusted workflow
code remain significant risks.

The runner should be stopped and deregistered after testing.

## Rollback

A failed deployment can be recovered using:

    kubectl rollout undo deployment/lab7-web -n lab7
    kubectl rollout status deployment/lab7-web -n lab7

A Kubernetes rollback restores the previous Deployment
revision but does not revert the Git repository. A permanent
source-code fix or Git revert is required when the repository
contains the faulty configuration.

## Evidence

Week 9 and Week 10 evidence is stored in lab7/evidence/.
