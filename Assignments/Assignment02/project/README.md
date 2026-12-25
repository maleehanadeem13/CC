# Assignment 02: Multi-Tier Web Stack (Terraform + Nginx)

## Architecture
```mermaid
flowchart TD
  client[Client] -->|HTTPS 443| igw[Internet Gateway] --> proxy[Nginx proxy]
  proxy -->|HTTP 80| web1[web-1 primary]
  proxy -->|HTTP 80| web2[web-2 primary]
  proxy -->|HTTP 80| web3[web-3 backup]
```

## Networking
`aws_vpc.myapp_vpc` is created in root `main.tf`. Its ID and default route table ID are passed to `modules/networking`, which creates the public subnet and Internet Gateway and adds `0.0.0.0/0` to the main route table. The subnet uses that table.

## Prerequisites
Terraform 1.9 or later, AWS CLI, region `ap-southeast-1`, and an SSH key at `~/.ssh/id_ed25519.pub`.

## Deploy
```bash
cp terraform.tfvars.example terraform.tfvars   # set a unique env_prefix
terraform init
terraform fmt -recursive
terraform validate
terraform plan -out=assignment02.tfplan
terraform apply assignment02.tfplan
terraform output
```

## Modules
| Module | Inputs | Outputs |
|---|---|---|
| networking | vpc_id, default_route_table_id, subnet_cidr_block, availability_zone, env_prefix | vpc_id, subnet_id, igw_id, route_table_id |
| security | vpc_id, env_prefix, my_ip | nginx_sg_id, backend_sg_id |
| webserver | env_prefix, instance_name, instance_type, ami_id, availability_zone, subnet_id, security_group_id, public_key, script_path, instance_suffix, common_tags | instance_id, public_ip, private_ip |

## Security groups
| Group | SSH 22 | Web inbound | Outbound |
|---|---|---|---|
| Nginx | Codespace /32 | 80, 443 from anywhere | all |
| Backend | Codespace /32 | 80 from Nginx group | all |

## Backends and tests
1. Put the three private IPs into the `upstream` block of `/etc/nginx/nginx.conf`; keep `backup` on web-3. Run `sudo nginx -t && sudo systemctl restart nginx`.
2. Test HTTPS, load balancing (`/backend-check`), cache MISS/HIT (`/?test=new`), and failover (`sudo systemctl stop httpd` on web-1, then web-2).
3. Copy `scripts/task6-setup.sh` and `scripts/health-check.sh` to the proxy. Run the setup, test 404, 502 and 429, and run the health check with the three private IPs.

The backup test shows web-3 serves when both primaries fail. The single proxy and single Availability Zone remain single points of failure.

## Logs
`/var/log/nginx/access.log`, `/var/log/nginx/error.log`, `/var/log/backend-health.log`, `/var/log/cloud-init-output.log`

## Troubleshooting
- 502: run `sudo nginx -t`, check private IPs, the port 80 rule and `httpd`.
- No cache HIT: repeat the identical URL.
- HTTPS verify fails: copy the current certificate again.

## Cleanup
```bash
terraform destroy
terraform state list
```
