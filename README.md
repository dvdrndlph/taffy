# taffy
Provision CRDW on AWS, leveraging OpenTofu and Ansible.

Clone like so:
```
git clone https://<github username>:<github token>github.com/dvdrndlph/taffy.git
```

## Workshop deployment
<img width="831" height="602" alt="image" src="https://github.com/user-attachments/assets/3c5463bb-c219-4d46-b88b-d6d8dfb5bc0d" />

### IvorySQL (required)
For a generic workshop, open link provided by AWS in a browser. We must start by creating a new EC2 instance on which we can run OpenTofu (a Terraform fork):

1. Accept agreement.
1. Open the IAM dashboard and click *Roles*.
1. Create a new role called `Terraformer` for the *AWS Service* EC2. Add the following permissions to this role:
   - AdministratorAccess
   - SystemAdministrator
1. Add an inbound rule to the default security group to allow `ssh` on port 22 from `0.0.0.0/0'. 
1. Create an EC2 instance with the following settings:
   - Name: `tofu`
   - OS image: `Amazon Linux`
   - Instance type: `t2.large`
   - Key pair: `tofu.pem` (Save to `~/Downloads/tofu.pem` and run `chmod 400 ~/Downloads/tofu.pem`.)
   - Network settings::Select existing security group: `default`
   - Advanced details::User data: Choose file `tofuify` from the repo root directory.
1. Open the `tofu` EC2 instance in the dashboard (by clicking its ID link in the *Success* message), note its assigned *Public IPv4 address*, and modify its IAM role:
   - *Actions* --> *Security* --> *Modify IAM Role*
   - Select `Terraformer` from the pick list.
   - Click *Update IAM role*.
1. Update your shell configuration, using the public IP address of the EC2 instance you just created:
```
export TOFU_IP=35.173.223.92
alias tf="ssh -i ~/Downloads/tofu.pem ec2-user@${TOFU_IP}"
```
Now log into the new `tofu` EC2 instance via `ssh`:
1. Open a new shell.
2. Log into the `tofu` EC2 instance:
```
tf
```
3. Clone this repo on the `tofu` system and get ready:
```
git clone https://<github username>:<github token>github.com/dvdrndlph/taffy.git
cd taffy
cp terraform.tfvars.template terraform.tfvars
```
4. Terraform:
```
tofu init
tofu validate
tofu plan
tofu apply --auto-approve
```
5. FIXME: The rest of this procedure is broken now, as `tofu` is outside of OpenTofu's control, ironically enough, and finds
itself in a different security group than `ivory`. So we can't get there from here. We want to Set up an `ssh` connection to `ivory`: 
```
source ./antsy
```
6. The public IP address for `ivory` is spewed out and saved in the `IVORY_HOST` environment variable. You can also 
look it up through the EC2 dashboard. At this point, we don't have ansible figured out. The script above copied some
scripts to `~/ansible` on the `ivory` system. Go there:
```
ssh $IVORY_HOST
```
7. Running on `ivory`, configure IvorySQL:
```
cd ansible
./instally
./configgy
```
8. Execute the following as the `ivorysql` user:
```
nohup ./datya &
nohup ./testy &
```
Use `nohup` to ensure the jobs run to completion. Idle shells get killed in a hurry. `datya` generates test data and `testy` runs test cases, deploying output to `/tmp` in a timestamp directory.

### Redshift (optional)
TODO: Push the test data to Redshift instance and time similar test queries.

### SQL Server (optional)
TODO: Cheat with RDS?

## Troubleshooting
On Mac, `ssh` can get wonky. Try this:
```
eval "$(ssh-agent -s)"
ssh-add ~/Downloads/tofu.pem
ssh-add -l
```

