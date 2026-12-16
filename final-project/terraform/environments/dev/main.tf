module "frontend" {
  source = "../../modules/frontend"

  environment                   = "dev"
  vpc_id                        = "vpc-09f164c3e166e37e7"
  subnet_id                     = "subnet-024ef07de6aa7cadc"
  ami_id                        = "ami-077b05da33b42e8ba"
  instance_type                 = "t3.micro"
  workstation_private_ip        = "172.31.19.152"
  workstation_security_group_id = "sg-0c5b492746eb7f64a"
  backend_port                  = 18081
  instance_profile              = "LabInstanceProfile"
}
