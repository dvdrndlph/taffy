# taffy
Provision CRDW on AWS, leveraging OpenTofu and Ansible.

Clone like so:
```
git clone https://<github username>:<github token>github.com/dvdrndlph/taffy.git
```

For workshop, open link provided by AWS in a browser. Do this:

1. Accept agreement.
2. Create an EC2 instance with the following settings:
   - Name: `tofu`
   - OS image: `Amazon Linux`
   - Instance type: `t2.large`
   - Key pair: `tofu.pem` (Save to `~/Downloads/tofu.pem`.)
   - Network settings::Select existing security group: `default`
   - Advanced details::User data: Choose file `tofuify` from the repo root directory.
3. Update your shell configuration, using the public IP address of the EC2 instance you just created like so:
```
export TOFU_IP=35.173.223.92
alias tf="ssh -i ~/Downloads/tofu.pem ec2-user@${TOFU_IP}"
```
4. Open a new shell.
5. Log into the `tofu` EC2 instance:
```
$ tf
```
6. Clone this repo on the `tofu` system:
```
git clone https://<github username>:<github token>github.com/dvdrndlph/taffy.git`
```
7. `$ cd taffy`
8. Terraform:
```
$ tofu init
$ tofu validate
$ tofu apply
```

