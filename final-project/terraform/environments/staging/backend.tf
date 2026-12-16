terraform {
  backend "s3" {
    bucket       = "acs730-final-tfstate-095587169727"
    key          = "staging/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}
