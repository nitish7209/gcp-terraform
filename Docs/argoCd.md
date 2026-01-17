# Argo CD + GitOps — Practical Notes

## 1. What is Argo CD?

Argo CD is a GitOps Continuous Delivery (CD) tool for Kubernetes.

**It ensures:**
- Kubernetes cluster state matches Git repository state
- Git is the single source of truth
- Argo CD runs inside the cluster
- Continuously compares Git vs Cluster
- Automatically syncs differences

---

## 2. What Argo CD is _NOT_

- Not a CI tool (does not build images)
- Not a replacement for Terraform
- Does not run tests
- Does not watch Docker registry directly (by default)

---

## 3. CI vs CD Responsibilities (**VERY IMPORTANT**)

**CI (Azure DevOps Pipeline):**
- Build Docker image
- Push image to registry
- Generate image tag
- Update Helm values in Git

**CD (Argo CD):**
- Watches Helm Git repo
- Reads image tag from Git
- Deploys to Kubernetes
- Self-heals and detects drift

---

## 4. Why Argo CD is needed when CI already deploys with Helm?

**Pipeline-driven CD (OLD):**  
`Pipeline → Helm → Kubernetes`

_Problems:_
- CI needs cluster-admin access
- No drift detection
- No Git-based audit trail
- Rollbacks are manual
- Risky for production

**GitOps CD with Argo CD (NEW):**  
`Pipeline → Git → Argo CD → Kubernetes`

_Benefits:_
- CI has no cluster access
- Git provides deployment history
- Easy rollback (`git revert`)
- Automatic drift correction
- Secure and scalable

---

## 5. Repo Structure (Best Practice)

**App Code Repo**
```
agent-neo/
├── src/
├── Dockerfile
├── azure-pipelines.yml
```
_Purpose:_
- Application code
- Build image
- Push image

_No Helm charts  
No Kubernetes YAML_

**Helm Charts Repo**
```
helm-charts/
├── agent-neo/
│   ├── Chart.yaml
│   ├── templates/
│   │   └── deployment.yaml
│   ├── values-staging.yaml
│   └── values-prod.yaml
```
_Purpose:_
- Desired Kubernetes state
- Watched by Argo CD

---

## 6. Helm Chart Requirement for GitOps

**values-staging.yaml**
```yaml
image:
  repository: completumregistry.azurecr.io/completumhealthagentneo
  tag: agent-neo-123
```

**deployment.yaml**
```yaml
image: "{{ .Values.image.repository }}:{{ .Values.image.tag }}"
```

- **Never hardcode image tags**
- **Never use `latest`**

---

## 7. What Changes in CI Pipeline?

**REMOVE from pipeline**
- `HelmDeploy@0`
- `--set image.tag=$(tag)`
- `useClusterAdmin: true`

**ADD to pipeline**

_Pipeline updates Helm repo instead of deploying:_
```bash
- bash: |
    set -euo pipefail

    echo "Cloning Helm charts repo"
    git clone https://$(System.AccessToken)@dev.azure.com/YOUR_ORG/DevOps/_git/helm-charts
    cd helm-charts/$(chartName)

    echo "Updating image tag in values-staging.yaml"
    yq -i ".image.tag = \"$(tag)\"" values-staging.yaml

    git config --global user.email "ci@devops.com"
    git config --global user.name "azure-devops-ci"

    if git diff --quiet; then
      echo "No changes to commit."
    else
      git commit -am "chore(staging): update agent-neo image to $(tag)"
      git push origin main
    fi
  displayName: Update Helm values repo

```
_This commit triggers deployment_

---

## 8. How Argo CD Knows Which Image to Deploy

- CI pushes new image
- CI updates `values-staging.yaml`
- Git commit happens
- Argo CD detects Git change
- Argo CD deploys new image
- Argo CD never guesses versions — Git tells it

---

## 9. Argo CD Application (Core Object)

**Example Application YAML:**
```yaml
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: agent-neo-staging
  namespace: argocd
spec:
  project: default
  source:
    repoURL: https://dev.azure.com/org/DevOps/_git/helm-charts
    targetRevision: main
    path: agent-neo
    helm:
      valueFiles:
        - values-staging.yaml
  destination:
    server: https://kubernetes.default.svc
    namespace: staging
  syncPolicy:
    automated:
      prune: true
      selfHeal: true
```

---

## 10. Argo CD UI vs YAML

- UI is a visual YAML generator
- Clicking **CREATE** = `kubectl apply -f application.yaml`
- Both are 100% equivalent
- UI is good for learning  
- YAML is best for production and GitOps

---

## 11. What Happens After Code Push (End-to-End)

```text
git push (app code)
   ↓
CI builds image
   ↓
CI pushes image
   ↓
CI updates Helm values in Git
   ↓
git push (helm repo)
   ↓
Argo CD detects change
   ↓
Argo CD deploys to cluster
```

---

## 12. Rollback (**VERY EASY**)

```sh
git revert <commit>
git push
```
_Argo CD automatically:_
- Detects revert
- Rolls back deployment
- No pipeline rerun

---

## 13. Permissions Model (Clean & Secure)

**CI Pipeline:**
- Push Docker image
- Push Git commits
- No Kubernetes access

**Argo CD:**
- Kubernetes RBAC only
- Runs inside cluster
- No cloud credentials needed

---

## 14. Cost of Argo CD

- Free (Open Source)
- No license cost
- Only small Kubernetes resource usage (about 500–700 MB RAM)

---

## 15. Key Takeaways (**MEMORIZE**)

- CI builds images
- Git defines versions
- Argo CD deploys
- Git change triggers deployment
- No Git change means no deployment

---

### **One-line Summary**

> **Argo CD replaces “pipeline → Kubernetes” with “Git → Kubernetes”.**