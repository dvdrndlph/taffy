# taffy
Provision CRDW on AWS, leveraging OpenTofu and Ansible.

Clone like so:
```
git clone https://<github username>:<github token>github.com/dvdrndlph/taffy.git
```

## Workshop deployment
<img width="831" height="602" alt="image" src="https://github.com/user-attachments/assets/3c5463bb-c219-4d46-b88b-d6d8dfb5bc0d" />



### IvorySQL (required)
For workshop, open link provided by AWS in a browser. Do this:

1. Accept agreement.
2. Open the IAM dashboard and click *Roles*.
3. Create a new role called `Terraformer` for the *AWS Service* EC2. Add the following permissions to this role:
   - AdministratorAccess
   - SystemAdministrator
4. Create an EC2 instance with the following settings:
   - Name: `tofu`
   - OS image: `Amazon Linux`
   - Instance type: `t2.large`
   - Key pair: `tofu.pem` (Save to `~/Downloads/tofu.pem` and run `chmod 400 ~/Downloads/tofu.pem`.)
   - Network settings::Select existing security group: `default`
   - Advanced details::User data: Choose file `tofuify` from the repo root directory.
5. Open the `tofu` EC2 instance in the dashboard (by clicking its ID link in the *Success* message), note its assigned *Public IPv4 address*, and modify its IAM role:
   - *Actions* --> *Security* --> *Modify IAM Role*
   - Select `Terraformer` from the pick list.
   - Click *Update IAM role*.
6. Log into the `tofu` instance via `ssh` and update your shell configuration, using the public IP address of the EC2 instance you just created like so:
```
export TOFU_IP=35.173.223.92
alias tf="ssh -i ~/Downloads/tofu.pem ec2-user@${TOFU_IP}"
```
7. Open a new shell.
8. Log into the `tofu` EC2 instance:
```
tf
```
9. Clone this repo on the `tofu` system:
```
git clone https://<github username>:<github token>github.com/dvdrndlph/taffy.git
cd taffy
```
10. Terraform:
```
tofu init
tofu validate
tofu apply
```
11. Set up ssh connection to `ivory`:
```
source ./antsy
```
12. The public IP address for `ivory` is spewed out and saved in the `IVORY_HOST` environment variable. You can also 
look it up through the EC2 dashboard. At this point, we don't have ansible figured out. The script above copied some
scripts to `~/ansible` on the `ivory` system. Go there:
```
ssh $IVORY_HOST
```
13. Running on `ivory`, configure IvorySQL:
```
cd ansible
./instally
./configgy
```
14. Copy the `ansible` directory to the `ivorysql` user's home directory and execute the following as the `ivorysql` user:
```
./datya
./testy
```
`datya` generates test data and `testy` runs test cases, deploying output to `/tmp` in a timestamp directory.

### Redshift (optional)
TODO: Push the test data to Redshift instance and time similar test queries.

### SQL Server (optional)
TODO: Cheat with RDS?

