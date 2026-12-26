# Deploy automatically when code is merged to main

```
Pull request --> tests run
Merge to main --> tests --> build Docker image --> push to ECR --> EC2 pulls it and restarts
```

You need an AWS account, a GitHub account and [Git for Windows](https://git-scm.com/download/win).
The setup is done once. After that, you only merge.

## 1. Push the app to GitHub

Create an empty **public** repository called `invoice-api` at https://github.com/new.
In PowerShell, in the folder that holds `main.py`:

```
git init -b main
git config user.name "YOUR_NAME"
git config user.email "YOUR_EMAIL"
git add main.py requirements.txt Dockerfile
git commit -m "Invoice API with Docker"
git remote add origin https://github.com/YOUR_USERNAME/invoice-api.git
git push -u origin main
```

## 2. Get two values for AWS

In PowerShell, with your GitHub username in the first line:

```
$r = irm https://api.github.com/repos/YOUR_USERNAME/invoice-api
"repo:$($r.owner.login)@$($r.owner.id)/$($r.name)@$($r.id):ref:refs/heads/main"
"$((irm https://checkip.amazonaws.com).Trim())/32"
```

The first line printed is your **GitHubSubject**. It tells AWS to trust only the main branch
of your repository. The second is your **AllowedIp**.

The subject uses GitHub's format for repositories created after July 15, 2026. An older
repository normally uses `repo:YOUR_USERNAME/invoice-api:ref:refs/heads/main` instead.

## 3. Create the AWS side

1. Extract `invoice-api-pipeline.zip` into your app folder, replacing files if asked.
2. Open https://console.aws.amazon.com/cloudformation/ and pick your region at the top right.
3. Choose **Create stack**, then **With new resources**, then **Upload a template file**,
   and select `deploy/aws-setup.yml`.
4. Name the stack `invoice-api` and paste the two values from step 2.
5. Tick the box that acknowledges IAM resources, then submit.
6. When it says `CREATE_COMPLETE`, open the **Outputs** tab.

This creates the EC2 server, a private image registry (ECR) and two limited IAM roles.
There is no SSH port and no AWS key to store.

## 4. Give GitHub the three values

In your repository: **Settings > Secrets and variables > Actions > Variables > New repository variable**.

| Variable | Value from the Outputs tab |
|---|---|
| `AWS_ROLE_ARN` | AWSROLEARN |
| `AWS_REGION` | AWSREGION |
| `INSTANCE_ID` | INSTANCEID |

They are not secrets, so they go under Variables and not Secrets.

## 5. Add the pipeline through a pull request

```
git switch -c add-pipeline
git add .
git status
git commit -m "Add tests and deploy pipeline"
git push -u origin add-pipeline
```

Check in `git status` that only project files are listed. On GitHub, open the pull request,
wait for the `test` check to pass, then **merge** it.
Watch the **Actions** tab. When `deploy` is green, open the `ApiUrl` from the Outputs tab.

## Every change after that

```
git switch main
git pull
git switch -c my-change
# edit main.py
git add main.py
git commit -m "Describe the change"
git push -u origin my-change
```

Open a pull request and merge it. The server updates by itself. There are a few seconds of
downtime while the container is replaced, and the in-memory invoices are cleared.

To block merging when tests fail, as real teams do: **Settings > Rules > Rulesets**, add a
branch ruleset for `main`, require a pull request, and require the `test` status check.

## If it doesn't work

| Problem | Check |
|---|---|
| Stack fails: provider already exists | Delete the failed stack. Create it again with CreateGitHubProvider set to `no`. |
| `Not authorized to perform sts:AssumeRoleWithWebIdentity` | GitHubSubject doesn't match. Repeat step 2 and update the stack. |
| `InvalidInstanceId` in the deploy step | The server is still starting. Wait a few minutes and re-run the job. |
| Page times out but `deploy` is green | Your home IP changed. Update the stack with a new AllowedIp. |
| ApiUrl stopped working after a stop and start | The server got a new public IP. Look it up in the EC2 console. |
| You want a shell on the server | EC2 console, select the server, **Connect**, then **Session Manager**. |

## When you finish

Delete the `invoice-api` stack in CloudFormation. That removes the server, the images and
the roles, so nothing keeps using credits or money.
