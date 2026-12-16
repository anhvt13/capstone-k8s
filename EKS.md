# EKS IAM Roles for Service Accounts (IRSA)
## Overview
 - Follow the principle of least privilege by assigning specific IAM roles to individual Kubernetes ServiceAccount. Pods using that ServiceAccount get temporary AWS credentials for access AWS services securely
## Security Benefit
 - No long-term AWS credentials inside containers: Applications do not need hardcoded AWS access keys or secrets stored in environment variables.
 - Pod level identity: An application (pod) can access AWS resources using its own identity rather than inheriting the entire worker node's permissions.
 - Fine-grained IAM permissions: Different Kubernetes ServiceAccounts can assume different IAM roles with different permissions.
 - Short-live credentials: STS issues temporary credentials instead of permanent access keys.
## Architecture

![IRSA Diagram](images/EKS-IAM-Role-ServiceAccount.jpg)
