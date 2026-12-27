project_id = "ramabhadran-sandbox"
region     = "asia-south1"

repository_id   = "swaathi-scientific-solutions"
image_name      = "swaathi-scientific-solutions-crun"
image_tag       = "latest"
app_context_dir = ".."
always_rebuild  = true

service_name          = "swaathi-scientific-solutions-crun"
service_account_id    = "swaathi-sci-crun-sa"
allow_unauthenticated = true

max_instance_count  = 3
keep_image_versions = 3
