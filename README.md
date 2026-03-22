# Automated & Free n8n on Google Cloud

This repository provides a 100% automated, production-ready, and entirely free `n8n` deployment stack using **Google Cloud Platform (GCP)**, **Terraform**, **Docker Compose**, and **GitHub Actions**.

Here is why this stack works great for personal projects:

- **Cost:** It strictly uses the GCP Always Free Tier (`e2-micro` + 30GB disk in `us-east1`). Zero monthly bills.
- **Secure Connections (HTTPS) Out of the Box:** It automatically sets up a secure lock (`https://`) for your custom URL, ensuring external apps completely trust your webhooks.
- **Stable & Self-Cleaning:** The server is configured with extra memory so it never crashes under heavy load. Plus, the automated pipeline silently cleans up old files behind the scenes, ensuring your 30GB disk never fills up.
- **Clean Setup:** You don't need to juggle messy configuration files on your laptop. All your settings are handled securely in the cloud.

---

## Prerequisites

Before deploying, make sure you have the following:

1. **Google Cloud Account:** [Create a free GCP account](https://cloud.google.com/docs/get-started) and set up a new project. Make sure to note down your `Project ID`.
2. **DuckDNS Account:** Go to [duckdns.org](https://www.duckdns.org/), log in, copy your `token`, and create a free subdomain (e.g., `my-n8n-setup`).
3. **Local Tools:** Install Terraform and the Google Cloud CLI (`gcloud`) on your machine.

### Installing Local Tools

**For macOS:**

If you don't already have Homebrew, install it first:

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```

Then, install both dependencies:

```bash
brew tap hashicorp/tap
brew install hashicorp/tap/terraform
brew install --cask google-cloud-sdk
```

**For Windows:**

Open PowerShell and use the built-in `winget` package manager:

```powershell
winget install Hashicorp.Terraform
winget install Google.CloudSDK
```

**For Linux:**

Please refer to the official [Terraform](https://developer.hashicorp.com/terraform/install) and [Google Cloud CLI](https://cloud.google.com/sdk/docs/install) native package repositories.

---

## Step 1: Provision the Hardware (Terraform)

We use Terraform locally to build the initial "empty house" server.

Here’s how to set it up:

1. **Authenticate to Google Cloud:** Open your terminal and run:

   ```bash
   gcloud auth application-default login
   ```

   *(Your browser will open to grant access)*

2. **Initialize and Apply:** Navigate into the repository folder and run:

   ```bash
   terraform init
   terraform apply -var="project_id=YOUR_GCP_PROJECT_ID" \
                   -var="duck_domain=YOUR_DUCKDNS_SUBDOMAIN" \
                   -var="duck_token=YOUR_DUCKDNS_TOKEN"
   ```

3. Type `yes` to confirm.

Within around 2 minutes, Google Cloud will build your free server, open the correct firewall ports, configure swap memory, install Docker, and map your DuckDNS domain directly to your new server's IP address.

*(Note: Don't put the `.duckdns.org` in the `duck_domain` variable, just the prefix!)*

---

## Step 2: Automate Software Deployments (GitHub Actions)

Once Terraform finishes, it's time to let GitHub deploy `n8n` and `Caddy`.

Here is the process:

1. **Add GitHub Secrets:** Go to your GitHub Repository -> **Settings** -> **Secrets and variables** -> **Actions** and create these 4 secrets:

   - `DOMAIN`: Exactly your full DuckDNS domain (e.g., `my-n8n-setup.duckdns.org`).
   - `GCP_VM_IP`: Also exactly your DuckDNS domain. *We use the domain instead of the numeric IP so deployments never break if Google restarts the server.*
   - `GCP_VM_USER`: The username of your Google Cloud server (usually your email alias).
   - `GCP_SSH_PRIVATE_KEY`: Your private SSH key used to log into the VM.

2. **Deploy via Git:** Simply push these files to the `main` branch:

   ```bash
   git add .
   git commit -m "Initial n8n deployment"
   git push origin main
   ```

GitHub Actions will instantly log into your server securely, dynamically generate the environment variables, pull the latest Caddy and n8n Docker images, and launch your encrypted application.

Wait 60 seconds for the SSL certificates to generate, and visit `https://YOUR_DOMAIN.duckdns.org`!

---

## Advanced: Full GitOps Infrastructure (Option B)

If you are an advanced DevOps engineer and explicitly do not want to run Terraform locally, this repository includes an optional fully automated workflow: `.github/workflows/terraform.yaml`.

Before using it, you must manually create a Google Cloud Storage (GCS) bucket to harbor your Terraform Remote State memory. You can create one instantly using your terminal:

```bash
gcloud storage buckets create gs://YOUR_GCP_PROJECT_ID-tf-state --project=YOUR_GCP_PROJECT_ID --location=us-east1
```

Once created, supply these additional GitHub Secrets to use the manual Terraform button in the Actions tab:

- `GCP_TF_SERVICE_ACCOUNT_KEY`: The raw JSON key of a highly privileged GCP Service Account.
- `GCP_TF_STATE_BUCKET`: The exact name of the bucket you just created (e.g., `YOUR_GCP_PROJECT_ID-tf-state`).
