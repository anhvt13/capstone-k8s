module "secret" {
  source = "./module/secret"
}

module "deployment" {
  source = "./module/deployment"

  db_url                        = "jdbc:postgresql://192.168.1.8:5432/anhvo"
  bff_certs_key_name            = module.secret.bff_certs_key_name
  capstone_credentials_key_name = module.secret.capstone_credentials_key_name
  driver_certs_key_name         = module.secret.driver_certs_key_name
}

module "service" {
  source = "./module/service"
}
