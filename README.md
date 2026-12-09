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
Now log into the new `tofu` EC2 instance via `ssh` to Terraform:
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

Set up an `ssh` connection to `ivory` on your local sysem and connect to it: 
1. Display the `ivory` system's private key: `tofu output -raw ivory_private_key`
2. Copy the private key contents to `~/Downloads/ivory.pem`.
3. Note `ivory`'s public IP address: `tofu output -raw ivory_public_ip`. (You can also 
look it up through the EC2 dashboard.)
4. `chmod 400 ~/Downloads/ivory.pem`
5. `ssh -i ~/Downloads/ivory.sql ec2-user@<ivory_public_ip>`
6. Clone this repo on `ivory` and move into position:
```
git clone https://github.com/dvdrndlph/taffy.git
cd taffy/ansible
```
7. Install and configure IvorySQL:
```
./instally
./configgy
```
8. Load benchmark data and benchmark IvorySQL:
```
sudo su - ivorysql
cd ansible
nohup ./datya &
nohup ./testy &
```
Use `nohup` to ensure the jobs run to completion. Idle shells get killed in a hurry. `datya` generates test data and `testy` runs test cases, deploying output to `/tmp` in a timestamp directory.
9. Add read-only users to IvorySQL by running `psql`:
```
create user redshift with password 'Sh1fty_Gr33dy';
\c pgbench_large
grant select on all tables in schema public;
\c pgbench_xlarge
grant select on all tables in schema public;
```

### sling configuration
1. Log into `ivory` as `ec2-user' and type `sling -h`. This will produce a `~/.sling/env.yaml` file.
2. Edit `~/.sling/env.yaml` to look like this:
```
# Environment Credentials for Sling CLI
# See https://docs.slingdata.io/sling-cli/environment

# Holds all connection credentials for Extraction and Loading
connections:
    pg_rs_large:
      type: postgres
      host: localhost
      port: 5432
      database: pgbench_large
      user: redshift
      password: <redshift_user_password>
      schema: public
      sslmode: disable
    pg_rs_xlarge:
      type: postgres
      host: localhost
      port: 5432
      database: pgbench_xlarge
      user: redshift
      password: <redshift_user_password>
      schema: public
      sslmode: disable

    rs_large:
      type: redshift
      host: my-redshift-cluster.cf4yecawlbgx.us-east-1.redshift.amazonaws.com
      port: 5439
      user: admin
      password: <cluster master password>
      database: dev
      schema: pgbench_large
      sslmode: require

# Global variables for specific settings, available to all connections at runtime
variables:
    SLING_ASSIST:
        agent: opencode
        default_install_scope: user
        hint_in_errors: true
```
3. Confirm your connections work:
```
sling conns test rs_large
sling conns test pg_rs_large
sling conns test pg_rs_xlarge
```

### Redshift (optional)
Push the test data to Redshift instance and time similar test queries.
1. Log into `ivory` as `ec2-user`.
2. `cd ~/taffy/sling`

### SQL Server (optional)
TODO: Cheat with RDS?

## Troubleshooting
On Mac, `ssh` can get wonky. Try this:
```
eval "$(ssh-agent -s)"
ssh-add ~/Downloads/tofu.pem
ssh-add -l
```

