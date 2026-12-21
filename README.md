# taffy
__THIS IS A WORK IN PROGRESS__

Provision a set of competing database technologies on AWS, leveraging [OpenTofu](https://opentofu.org) (a fork of [Terraform](https://developer.hashicorp.com/terraform)), with currently unfilled aspirations of doing something useful with [Ansible](https://docs.ansible.com). 

We include the following databases:
- [IvorySQL](https://ivorysql.org) (a PostgreSQL fork with an Oracle-compatibility mode) deployed to EC2
- Microsoft SQL Server deployed to EC2
- Amazon Redshift

We take advantage of [pgbench](https://www.postgresql.org/docs/current/pgbench.html) and [Sling](https://slingdata.io) to generate and distribute test data, respectively.

For development, clone like so on your local computer:
```
git clone https://<github username>:<github token>@github.com/dvdrndlph/taffy.git
```
It is annoying, but I recommend coding locally, pushing to GitHub, and then pulling to repos you have on AWS. Having personal GitHub tokens sitting on these workshop systems should give one pause. 

## Motivation
Imagine you are a long-time Oracle Database administrator who is suddenly compelled to migrate your local Oracle instance to a different database technology in the AWS cloud. This project streamlines an evaluation process to inform your decision to redirect money from Larry Ellison (and maybe Michael Dell) to Jeff Bezos (and maybe Bill Gates).

## Generic workshop deployment
<img width="831" height="602" alt="image" src="https://github.com/user-attachments/assets/43a6040d-4f6f-48a1-84ea-3efdc6ba0743" />

For a generic workshop, open the link provided by AWS in a browser.
1. Accept agreement.
2. Open CloudShell.
3. Clone this repo system and get ready:
```
sudo dnf install git -y
git clone https://github.com/dvdrndlph/taffy.git
cd taffy
```
This should also work with any paid AWS account, but costs will mount. The current configurations are quite large to enable stress testing. This is all configurable through `terraform.tfvars`.

### Ansibly `antsy`

__NOT YET IMPLEMENTED__

If you feel lucky, you can try deploying the whole infrastructure in one go:
```
./antsy
```

This will load the benchmark data, but will execute no tests. To run full suite of tests:
```
./tentsy
```

### Manual steps
__RESUME HERE__

#### IvorySQL (required)
The IvorySQL instance drives the test data generation for all other database systems. It is the straw that stirs the drink.

[^1]: The contents of your home directory here will persist throughout the workshop, but the environment is subject to periodic purges. Have no fear. Just rerun `tofuify` and carry on.

1. Get the input settings and OpenTofu code ready [^1]:
```
cp terraform.tfvars.template terraform.tfvars
./tofuify
```
2. Edit `terraform.tfvars` and set `redshift_password` to a value of your choosing.
3. Terraform:
```
tofu init
tofu validate
tofu plan
tofu apply --auto-approve
```
4. Connect to `ivory` through the AWS EC2 dashboard. (You may also use your own `ssh` client to connect. Private key and IP address are available via `tofu output`.)
5. Clone this repo on `ivory` and install/configure IvorySQL:
```
sudo dnf install git -y
git clone https://github.com/dvdrndlph/taffy.git
cd taffy/ansible
./instally && ./configgy
source ~/.bashrc
```
6. Run the following as the `ivorysql` user (the `ivy` alias should handle the `sudo su - ivorysql`) to install the `ivy_mooncake` PostgreSQL extension to enable mirroring column-store tables, needed for performant analytical queries:
```
cd ansible
./moonwalk
```  
7. Load benchmark data and benchmark IvorySQL [^2]:
```
sudo su - ivorysql
cd ansible
nohup ./datya &
nohup ./testy &
```
8. Add read-only users to IvorySQL by running `psql`:
```
create user redshift with password '<PASSWORD_SETTING>';
\c pgbench_large
grant select on all tables in schema public to redshift;
\c pgbench_xlarge
grant select on all tables in schema public to redshift;
```
[^2]: Use `nohup` to ensure the jobs run to completion. Idle shells get killed in a hurry. `datya` generates test data and `testy` runs test cases, deploying output to `/tmp` in a timestamp directory.
#### sling configuration
1. Log into `ivory` as `ec2-user` and type `sling -h`. This will produce a `~/.sling/env.yaml` file.
2. `cp ~/taffy/sling/env.yaml ~/.sling/env.yaml` and edit to taste. (Set the passwords per your `tofu` configuration.)
3. Confirm your connections work:
```
sling conns test rs_large
sling conns test pg_rs_large
sling conns test pg_rs_xlarge
```

#### Redshift (optional)
Push the test data to Redshift instance: 
1. Log into `ivory` as `ec2-user`.
2. `cd ~/taffy/sling`
3. `sling run -r redshift_large.yaml`
4. Etc.

Time test queries:
1. Talk to redshift somehow.
2. Run a set of queries.

#### SQL Server (optional)
Push the test data to `mssql` instance: 
1. Log into `ivory` as `ec2-user`.
2. `cd ~/taffy/sling`
3. `sling run -r ms_large.yaml`
4. Etc.

Time test queries:
1. Log into `mssql` Ubuntu server EC2 instance.
2. `cd ansible`
3. `test_mssql`

## Troubleshooting
On Mac, `ssh` can get wonky. Try this:
```
eval "$(ssh-agent -s)"
ssh-add ~/Downloads/tofu.pem
ssh-add -l
```
## To do
I am daunted:
1. ~~Get the pgbench data into Redshift.~~
2. Get the pgbench data into SQL Server.
3. Develop specific query sets for OLTP and OLAP workloads.
4. Segregate code for competing technologies into files of their own.
5. Leverage symbolic links to deploy subsets of the available systems under test.
6. Provide multiple configuration files to control the size of the AWS footprint when deploying.
   
## Terraforming from an EC2 instance (defunct?)
*This was the original drill when it didn't seem that CloudShell was usable for OpenTofu. I retain this procedure here as an alternative method for getting the ball rolling or if the unstable environment in CloudShell gets unbearable.*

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
Now log into the new `tofu` EC2 instance via `ssh` to Terraform:
1. Open a new shell.
2. Log into the `tofu` EC2 instance:
```
tf
```
3. Clone this repo on the `tofu` system and get ready:
```
git clone https://github.com/dvdrndlph/taffy.git
cd taffy
cp terraform.tfvars.template terraform.tfvars
```
