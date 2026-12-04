# ACS730 Assignment 2 - Configuration Management and Golden AMI

## 1. Architecture and Deployment

This assignment demonstrates two approaches to deploying an Apache web server on AWS EC2.

The first approach uses Terraform to provision an Amazon Linux 2023 EC2 instance and Ansible to configure Apache after launch.

The second approach uses Packer to build a Golden AMI with Apache already installed and enabled. Terraform then launches an EC2 instance from this custom AMI.

AWS region: us-east-1

Both approaches use the existing LabInstanceProfile and AWS Systems Manager (SSM). The web security group allows HTTP traffic on port 80 and outbound connectivity required for SSM. No inbound SSH access is configured.

## 2. Dynamic Inventory and Ansible Role

Ansible uses the amazon.aws.aws_ec2 dynamic inventory plugin.

The inventory discovers running EC2 instances using these tags:

- Project: acs730-assignment2
- Role: web
- Deployment: ansible

This ensures that the Ansible configuration targets the Terraform + Ansible instance and excludes the Golden AMI instance.

The assignment2_webserver role contains:

- defaults: configurable web server variables.
- tasks: Apache installation, web page deployment, and service configuration.
- handlers: Apache restart when the template changes.
- templates: Jinja2 template for the web page.

The role installs Apache, deploys the custom index.html page, and ensures that the service is enabled and running.

## 3. Connection Method: AWS Systems Manager

The selected connection method is AWS Systems Manager (SSM), using the community.aws.aws_ssm Ansible connection plugin.

This approach avoids inbound SSH access and permanent private SSH keys. Ansible uses the AWS session credentials and a private S3 bucket for SSM file transfer.

SSM also provides centralized instance management without exposing SSH to the internet.

## 4. Idempotency Verification

The Ansible playbook was executed twice against the same instance.

First execution:
- The Jinja2 template was deployed and the Apache restart handler was triggered.
- Apache installation and service configuration were already in the desired state.
- Observed recap: changed=2.

Second execution:
- All tasks completed successfully without additional configuration changes.
- Observed recap: changed=0, unreachable=0, failed=0.

This demonstrates idempotency: once the desired state is reached, subsequent playbook executions do not make unnecessary changes.

## 5. Packer Golden AMI

Packer was used to build a custom Amazon Machine Image from Amazon Linux 2023.

The Packer provisioner:
- Installs Apache using dnf.
- Enables the Apache service.
- Deploys a custom HTML page.
- Starts Apache.

Golden AMI:
- AMI ID: ami-0805e834740f64366
- Snapshot ID: snap-0e73399d00cedbd1d

The resulting AMI reached the available state. A Terraform instance launched from this image returned HTTP 200 OK.

## 6. Deployment Results and Comparison

Terraform + Ansible:
- Instance ID: i-0773f4bb90d863a8e
- AMI: ami-0aacbf72109c53c0c
- Public IP: 54.175.177.85
- HTTP response: 200 OK
- Configuration: Apache installed after launch through Ansible over SSM.

Packer Golden AMI:
- Instance ID: i-0b989715f49f7ae44
- AMI: ami-0805e834740f64366
- Public IP: 34.226.249.150
- Launch time: 04:14:35 UTC
- HTTP verification: 04:16:43 UTC
- Observed launch-to-HTTP-check interval: 2 minutes 8 seconds.
- HTTP response: 200 OK.

The first HTTP response timestamp for the Ansible instance was not captured. Therefore, the two launch-to-HTTP intervals cannot be compared as a controlled benchmark.

### Recommendation

For dozens of deployments per day, a Golden AMI is recommended. It provides a preconfigured and consistent server image, reducing repeated configuration work during deployment. The image must be rebuilt when the server configuration changes.

For monthly deployments, Terraform + Ansible is recommended. It provides flexibility because configuration is applied after instance creation and avoids maintaining a new AMI for every configuration change.

## 7. Evidence

The evidence directory contains:

- inventory-graph.txt: Dynamic AWS EC2 inventory.
- idempotency-run1.txt: First Ansible configuration run.
- idempotency-run2.txt: Second Ansible run, with zero changes on both instances.
- golden-ami-comparison.txt: Deployment comparison and HTTP verification results.
- golden-ami.jpg: Golden AMI details and available status.
- pipeline-run.jpg: GitHub Actions successful deployment pipeline screenshot.

The GitHub Actions pipeline completed successfully. Terraform validation, planning and deployment, SSM connectivity, dynamic inventory, both Ansible runs, HTTP verification, evidence upload, and resource cleanup all passed.

## 8. Cleanup

After collecting all required evidence, remove only the resources created for Assignment 2:

- Terraform-managed EC2 instances.
- Assignment 2 security group.
- Packer Golden AMI.
- Golden AMI EBS snapshot.
- Assignment 2 SSM transfer bucket.

Do not remove the pre-existing workstation or resources belonging to other labs.

## 9. Academic Integrity Statement

I confirm that I reviewed the submitted work and that the implementation and evidence reflect the work completed for this assignment. I used AI assistance for troubleshooting and technical guidance, and I reviewed and tested the resulting configuration and deployment. All external assistance and resources are acknowledged as required by the course academic integrity policy.
