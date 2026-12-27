terraform {
  backend "gcs" {
    bucket = "tfstate-swaathi-sci-asia-south1"
    prefix = "swaathi-scientific-solutions/prod"
  }
}
