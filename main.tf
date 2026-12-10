locals {
  # Every resource name starts with this, e.g. "tf-fundamentals-dev-vpc".
  name_prefix = "${var.project_name}-${var.environment}"
}

module "vpc" {
  source = "./modules/vpc"

  name_prefix    = local.name_prefix
  cidr_block     = var.vpc_cidr
  public_subnets = var.public_subnets
}

# Composition: the web module is wired to the vpc module purely through outputs and inputs.
# Neither module knows the other exists.
module "web" {
  source = "./modules/web"

  name_prefix   = local.name_prefix
  vpc_id        = module.vpc.vpc_id
  subnet_id     = module.vpc.public_subnet_ids["a"]
  ami_id        = var.web_ami_id
  instance_type = var.web_instance_type
}

# ---------------------------------------------------------------------------
# Refactoring history. Each block maps an old address to its new one so that
# existing infrastructure is moved in state, never destroyed and re-created.
# Terraform follows chains (public_a -> public["a"] -> module.vpc...).
# ---------------------------------------------------------------------------

# Lesson 4: the single subnet became one entry of a for_each map.
moved {
  from = aws_subnet.public_a
  to   = aws_subnet.public["a"]
}

moved {
  from = aws_route_table_association.public_a
  to   = aws_route_table_association.public["a"]
}

# Lesson 5: the network moved into modules/vpc.
moved {
  from = aws_vpc.main
  to   = module.vpc.aws_vpc.this
}

moved {
  from = aws_internet_gateway.main
  to   = module.vpc.aws_internet_gateway.this
}

moved {
  from = aws_subnet.public
  to   = module.vpc.aws_subnet.public
}

moved {
  from = aws_route_table.public
  to   = module.vpc.aws_route_table.public
}

moved {
  from = aws_route_table_association.public
  to   = module.vpc.aws_route_table_association.public
}
