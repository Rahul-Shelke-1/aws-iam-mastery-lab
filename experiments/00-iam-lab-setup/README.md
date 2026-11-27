# Experiment 00 — AWS IAM & OpenTofu Lab Environment Setup

![iam-lab-setup](/docs/architecture/exp-00-iam-lab-setup.svg)

## 1. Overview

### Objective

Establish a secure, reproducible, and testable development environment for learning AWS IAM and building infrastructure using OpenTofu.

The environment provides two execution targets:

- **Local environment:** Floci running through Docker for local AWS API development and integration testing.
- **AWS development environment:** A dedicated AWS sandbox account for validating actual AWS services, IAM behavior, and OpenTofu deployments.

This experiment also establishes the identity strategy, AWS CLI profiles, OpenTofu configuration, testing approach, state management, security practices, and cost-control procedures that subsequent experiments will follow.

### Goals

- Establish a consistent workstation development environment.
- Configure Floci for local AWS service emulation.
- Configure a dedicated AWS sandbox account.
- Establish separate identities for administration, OpenTofu provisioning, and permission testing.
- Configure explicit AWS CLI profiles.
- Establish separate OpenTofu configurations for local and AWS environments.
- Introduce automated testing using pytest and OpenTofu testing tools.
- Establish OpenTofu state protection and cost-control practices.
- Document architecture decisions and operational procedures.

## 2. Architecture

### 2.1 Environment Architecture

The lab uses two execution environments with a shared testing and automation layer.

```text
                       Developer Workstation
                  OpenTofu | Python | AWS CLI
                       Docker | Git | pytest
                              |
                +-------------+-------------+
                |                           |
                v                           v
        Local Environment           AWS Development Environment
                |                           |
          Docker Compose                 AWS Account
                |                           |
              Floci                     IAM / STS
                |                       S3 / Lambda
          AWS API Emulator              Other AWS Services
                |                           |
                +-------------+-------------+
                              |
                       Testing Layer
                              |
                  pytest | tftest | boto3
                              |
                    Validation & Reports
```

### 2.2 Environment Responsibilities

| Environment | Purpose | Target |
|---|---|---|
| Local | Fast development and integration testing | Floci |
| Dev | Actual AWS infrastructure validation | AWS sandbox account |

**Important:** Floci is an AWS service emulator, not an AWS account. Its service coverage and behavior may differ from real AWS. Real AWS integration tests remain necessary for behavior that depends on actual AWS IAM authorization and service semantics.

### 2.3 Testing Stages

| Stage | Execution | Purpose |
|---|---|---|
| Static validation | Workstation | OpenTofu formatting, validation, Python and policy checks |
| Local integration | Floci | Verify supported AWS API interactions |
| Cloud integration | AWS Dev | Verify actual AWS behavior and infrastructure |

The testing strategy follows a testing pyramid:

- Many fast static and unit tests.
- More selective Floci integration tests.
- A smaller number of controlled AWS integration tests.

## 3. Prerequisites

### 3.1 Required Tools

| Tool | Purpose |
|---|---|
| OpenTofu | Infrastructure as Code |
| AWS CLI v2 | AWS authentication and service interaction |
| Docker | Local development environment |
| Docker Compose | Floci orchestration |
| Python | Test automation |
| pytest | Test execution |
| tftest | OpenTofu testing |
| boto3 | AWS API interaction |
| Git | Version control |

### 3.2 Installation Verification

```bash
tofu version
aws --version
docker --version
docker compose version
python3 --version
git --version
```

Record the installed versions in the experiment results.

## 4. Floci Environment

### 4.1 Purpose

Floci provides a local environment for developing and testing supported AWS service interactions without provisioning actual AWS resources.

### 4.2 Docker Compose

Floci is managed through Docker Compose.

```bash
docker compose -f docker-compose.yaml up -d
```

Verify the container:

```bash
docker ps
```

Check Floci health:

```bash
curl http://localhost:4566/_floci/health
```

Stop the environment:

```bash
docker compose -f docker-compose.yaml down -v
```

### 4.3 AWS CLI Profile

Configure the local profile:

```bash
aws configure --profile floci
```

Example values:

```text
AWS Access Key ID: test
AWS Secret Access Key: test
Default region: ap-south-1
Output format: json
```

Test connectivity:

```bash
aws --profile floci \
  --endpoint-url=http://localhost:4566 \
  sts get-caller-identity
```

**Important:** The `floci` profile does not automatically redirect requests to Floci. The endpoint must be configured explicitly.

## 5. AWS Sandbox Environment

### 5.1 Account Strategy

Use a dedicated AWS sandbox account for cloud experiments.

Initially, the lab uses a single AWS account. Separate development, staging, and production accounts can be introduced as the platform evolves.

### 5.2 Root Account Security

- Secure the root account.
- Enable MFA.
- Do not create root access keys.
- Use root only for account recovery and exceptional account-level operations.

### 5.3 Human Access

Use AWS IAM Identity Center for human authentication.

Configure the administrative profile:

```bash
aws configure sso --profile admin
```

Authenticate:

```bash
aws sso login --profile admin
```

Verify identity:

```bash
aws sts get-caller-identity --profile admin
```

### 5.4 OpenTofu Execution Role

OpenTofu should use a dedicated assumed IAM role with permissions appropriate to the resources being provisioned.

Avoid using a permanent IAM user with long-lived access keys as the standard OpenTofu execution identity.

The OpenTofu role should gradually follow least-privilege principles as the experiments progress.

### 5.5 AWS Budget

Configure a monthly AWS Budget with email alerts.

Illustrative budget:

| Threshold | Action |
|---|---|
| 50% | Email notification |
| 80% | Email notification |
| 100% | Immediate review and cleanup |

A budget provides alerts; it is not a hard spending limit.

## 6. Identity and AWS CLI Profile Strategy

### 6.1 AWS CLI Profiles

| Profile | Target | Purpose |
|---|---|---|
| `floci` | Floci | Local AWS API testing |
| `admin` | AWS Dev | Human administration |
| `tofu-dev` | AWS Dev | OpenTofu provisioning |
| `readonly-dev` | AWS Dev | Resource inspection |
| `tofu-stage` | Future Stage | Stage provisioning |
| `tofu-prod` | Future Prod | Controlled production deployment |

### 6.2 Identity and Permission Matrix

| Principal | Identity Type | Responsibility |
|---|---|---|
| Root | AWS root | Account recovery and exceptional tasks |
| admin | Identity Center permission set | Human administration |
| tofu-dev | Assumed IAM role | Infrastructure provisioning |
| readonly-dev | Assumed IAM role | Read-only inspection |
| developer-alice | IAM user | IAM learning experiments |
| Floci | Local emulator | Local integration testing |

### 6.3 Identity Separation

The following separation must be maintained:

```text
tofu-dev
    |
    +-- Provisions IAM users, policies, roles and test resources

developer-alice
    |
    +-- Tests permissions assigned to Alice

readonly-dev
    |
    +-- Inspects resources without modifying them

admin
    |
    +-- Performs authorized human administration
```

Rules:

- Never use root credentials for routine development.
- Never use `developer-alice` to provision infrastructure.
- Never use human administrator credentials as application credentials.
- Use temporary credentials and role assumption where appropriate.
- Keep production deployment permissions separate from development permissions.

## 7. OpenTofu Environment Configuration

### 7.1 Environment Separation

Maintain separate OpenTofu configurations for local and AWS development environments.

```text
environments/
├── local/
│   ├── providers.tf
│   ├── backend.tf
│   └── tofu.tfvars.example
│
└── dev/
    ├── providers.tf
    ├── backend.tf
    └── tofu.tfvars.example
```

### 7.2 AWS Development Provider

The development environment must explicitly select the OpenTofu execution profile.

```hcl
provider "aws" {
  region  = "ap-south-1"
  profile = "tofu-dev"
}
```

### 7.3 Floci Provider

Floci must use a separate provider configuration with an explicit endpoint and emulator-specific credentials.

Do not assume changing the AWS profile alone switches OpenTofu from real AWS to Floci.

### 7.4 Account Preflight

Before provisioning resources in AWS, verify the active identity:

```bash
aws sts get-caller-identity --profile tofu-dev
```

Confirm:

- Expected AWS account ID.
- Expected assumed role.
- Expected AWS region.
- Appropriate permissions.
- No unintended existing test resources.

Do not proceed if the target account is unexpected.

## 8. Testing Strategy

### 8.1 Testing Tools

| Tool | Responsibility |
|---|---|
| OpenTofu CLI | Formatting, initialization, validation and planning |
| OpenTofu native tests | OpenTofu configuration testing |
| tftest | Python-driven OpenTofu testing |
| pytest | Test organization and execution |
| boto3 | AWS API interactions |
| Floci | Local AWS API integration |

### 8.2 Static Validation

Run:

```bash
tofu fmt -check -recursive
tofu validate
```

Python tests:

```bash
pytest tests/unit/
```

### 8.3 Local Integration Tests

Start Floci:

```bash
docker compose -f docker/floci/compose.yaml up -d
```

Run local tests:

```bash
pytest tests/local/
```

These tests should target the Floci endpoint explicitly.

### 8.4 AWS Integration Tests

AWS integration tests should be controlled and explicitly executed against the development account.

Recommended workflow:

1. Verify the AWS account and identity.
2. Verify the target region.
3. Check that previous test resources are cleaned up.
4. Provision temporary resources.
5. Execute pytest and boto3 assertions.
6. Destroy temporary resources.
7. Verify cleanup.
8. Preserve test reports and logs.

Example:

```bash
pytest tests/aws/
```

Cloud integration tests should never run against production or an unverified account.

## 9. OpenTofu State and Security

### 9.1 Initial State Strategy

Use local OpenTofu state for the initial experiments when working on a single machine.

Requirements:

- Keep state files out of Git.
- Protect state files because they can contain sensitive values.
- Do not share state files or credentials.
- Do not commit sensitive OpenTofu plans.

### 9.2 Future Remote State

Introduce an S3 remote backend as the lab grows.

A possible future layout:

```text
s3://tofu-state-bucket/
└── iam-mastery/
    └── dev/
        ├── experiment-01.tfstate
        ├── experiment-02.tfstate
        └── experiment-03.tfstate
```

Use S3 state locking with `use_lockfile` where supported by the OpenTofu version.

The state bucket should be managed separately from temporary experiment resources.

### 9.3 Git Ignore

Add the following baseline:

```gitignore
# OpenTofu
**/.tofu/*
*.tfstate
*.tfstate.*
*.tfplan
crash.log
crash.*.log
.tofu.lock.hcl.local

# Sensitive variable files
*.tfvars
*.tfvars.json
!*.example.tfvars

# Python
.venv/
__pycache__/
.pytest_cache/
.coverage
htmlcov/

# Environment and secrets
.env
.env.*
!.env.example

# AWS credentials
.aws/
```

**Important:** Keep `.tofu.lock.hcl` under version control. Do not place your actual AWS credentials directory inside the repository.

## 10. Cost Control and Resource Lifecycle

### 10.1 Resource Classification

| Category | Examples | Lifecycle |
|---|---|---|
| Temporary | Lambda test functions, IAM lab users | Destroy after testing |
| Persistent | OpenTofu state bucket | Retain |
| Cost-sensitive | SageMaker endpoints, NAT gateways, RDS | Explicit approval and cleanup |
| Security-critical | IAM roles, KMS keys, CloudTrail | Carefully managed |

### 10.2 Mandatory Resource Tags

```hcl
tags = {
  Project     = "aws-iam-mastery-lab"
  Environment = "dev"
  Owner       = "personal-lab"
  ManagedBy   = "OpenTofu"
  Experiment  = "experiment-00"
  CostCenter  = "learning"
}
```

### 10.3 Cleanup Requirements

Every cloud integration experiment must:

- Identify the resources it creates.
- Define which resources are temporary and persistent.
- Destroy temporary resources after execution.
- Verify that resources have actually been removed.
- Document any resource that must be retained.

Deleting OpenTofu configuration alone is not sufficient evidence that all resources have been cleaned up.

## 11. Repository Structure

The repository should separate environments, experiments, reusable modules, tests, and operational scripts.

```text
aws-iam-mastery/
│
├── environments/
│   ├── local/
│   └── dev/
│
├── experiments/
│   ├── 00-lab-setup/
│   │   └── README.md
│   ├── 01-single-iam-user/
│   ├── 02-programmatic-credentials/
│   ├── 03-default-deny/
│   └── 04-first-iam-policy/
│
├── modules/
│   ├── iam-user/
│   ├── iam-policy/
│   ├── iam-role/
│   └── s3-bucket/
│
├── tests/
│   ├── unit/
│   ├── local/
│   └── aws/
│
├── scripts/
│   ├── floci-up.sh
│   ├── floci-down.sh
│   ├── aws-preflight.sh
│   ├── cloud-test.sh
│   └── cleanup.sh
│
├── docker/
│   └── floci/
│       └── compose.yaml
│
├── .github/
│   └── workflows/
│
├── .gitignore
├── Makefile
├── pyproject.toml
└── README.md
```

Keep individual experiments self-contained initially. Extract reusable OpenTofu modules when implementations are repeated and their interfaces are understood.

## 12. Architecture Decision Records

Record the following initial decisions:

| ADR | Decision |
|---|---|
| ADR-001 | Floci is the local AWS emulator |
| ADR-002 | A dedicated AWS sandbox account is used for cloud experiments |
| ADR-003 | IAM Identity Center is used for human access |
| ADR-004 | OpenTofu uses an assumed role instead of a permanent IAM user |
| ADR-005 | AWS profiles are explicitly configured per environment |
| ADR-006 | pytest and OpenTofu testing tools are used for automated validation |
| ADR-007 | Cloud integration tests use disposable resources and mandatory cleanup |
| ADR-008 | OpenTofu state is separated by environment and protected |

Each ADR should explain its context, decision, consequences, and alternatives where relevant.

## 13. Execution Checklist

### Workstation

- [ ] Install and verify OpenTofu.
- [ ] Install and configure AWS CLI v2.
- [ ] Install Docker and Docker Compose.
- [ ] Install Python and create a virtual environment.
- [ ] Install Git and configure the repository.

### Local Environment

- [ ] Start Floci using Docker Compose.
- [ ] Configure the `floci` AWS CLI profile.
- [ ] Verify Floci health and endpoint access.
- [ ] Run a basic AWS API integration test.

### AWS Account

- [ ] Select or create a dedicated AWS sandbox account.
- [ ] Secure the root user and enable MFA.
- [ ] Configure IAM Identity Center.
- [ ] Configure `admin` and `tofu-dev` profiles.
- [ ] Establish a dedicated OpenTofu execution role.
- [ ] Configure an AWS Budget and email alerts.

### OpenTofu and Testing

- [ ] Create local and dev environment configurations.
- [ ] Configure explicit AWS profiles.
- [ ] Establish protected local OpenTofu state.
- [ ] Configure pytest and tftest.
- [ ] Create static and Floci test suites.
- [ ] Create an AWS account preflight check.
- [ ] Document cleanup and cost-control procedures.

### Repository and Documentation

- [ ] Add `.gitignore` and protect OpenTofu state.
- [ ] Document the account and identity matrices.
- [ ] Document the environment and testing architecture.
- [ ] Record architecture decisions in ADRs.

## 14. Validation Results

Record actual execution results after completing the experiment.

| Validation | Expected Result | Actual Result | Status |
|---|---|---|---|
| OpenTofu installation | Version displayed | Pending | Pending |
| AWS CLI installation | Version displayed | Pending | Pending |
| Docker installation | Version displayed | Pending | Pending |
| Floci startup | Container healthy | Pending | Pending |
| Floci API test | API request succeeds | Pending | Pending |
| AWS SSO authentication | Authentication succeeds | Pending | Pending |
| OpenTofu identity | Expected role returned | Pending | Pending |
| OpenTofu formatting | No formatting changes required | Pending | Pending |
| OpenTofu validation | Configuration valid | Pending | Pending |
| Unit tests | Tests pass | Pending | Pending |
| Local integration tests | Tests pass | Pending | Pending |
| AWS preflight | Expected account verified | Pending | Pending |
| Budget configuration | Budget and alerts configured | Pending | Pending |
| State protection | State excluded from Git | Pending | Pending |

Update this table with real results. Do not mark a test as successful until it has actually been executed.

## 15. Evidence

Store screenshots and relevant execution evidence in the experiment directory.

```text
experiments/00-lab-setup/
├── README.md
└── evidence/
    ├── 01-tool-versions.png
    ├── 02-floci-running.png
    ├── 03-floci-api-test.png
    ├── 04-aws-sso-login.png
    ├── 05-tofu-identity.png
    ├── 06-tofu-validation.png
    ├── 07-local-tests.png
    ├── 08-aws-budget.png
    └── 09-gitignore-verification.png
```

Avoid including access keys, secret credentials, account-sensitive information, OpenTofu state contents, or other sensitive data in screenshots.

## 16. Lessons Learned

Document the important concepts established during this experiment:

- Floci and AWS are separate execution environments.
- An AWS CLI profile selects credentials and configuration; it does not itself define a security boundary.
- AWS accounts provide stronger isolation than CLI profiles.
- OpenTofu provisioning credentials must be separate from IAM identities being tested.
- Human access should use IAM Identity Center and temporary credentials.
- OpenTofu state can contain sensitive information.
- Floci cannot replace real AWS integration testing.
- AWS Budgets provide alerts, not hard spending limits.
- Cloud integration tests require explicit cleanup and verification.

## 17. References

- [AWS IAM Documentation](https://docs.aws.amazon.com/iam/)
- [AWS IAM Identity Center](https://docs.aws.amazon.com/singlesignon/)
- [AWS CLI Documentation](https://docs.aws.amazon.com/cli/)
- [OpenTofu AWS Provider](https://registry.tofu.io/providers/hashicorp/aws/latest/docs)
- [OpenTofu Documentation](https://developer.hashicorp.com/tofu/docs)
- [Floci Documentation](https://docs.floci.cloud/)
- [pytest Documentation](https://docs.pytest.org/)
- [tftest Documentation](https://pypi.org/project/tftest/)
- [boto3 Documentation](https://boto3.amazonaws.com/v1/documentation/api/latest/index.html)

---

**Experiment:** 00 — AWS IAM & OpenTofu Lab Environment Setup

**Milestone:** M01 — IAM Foundations

**Status:** In Progress