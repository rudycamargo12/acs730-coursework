module "frontend" {
  source = "../../modules/frontend"

  environment                   = "prod"
  vpc_id                        = "vpc-09f164c3e166e37e7"
  subnet_id                     = "subnet-0019ef84c86134e3e"
  ami_id                        = "ami-077b05da33b42e8ba"
  instance_type                 = "t3.micro"
  workstation_private_ip        = "172.31.19.152"
  workstation_security_group_id = "sg-0c5b492746eb7f64a"
  backend_port                  = 18083
  instance_profile              = "LabInstanceProfile"
}
