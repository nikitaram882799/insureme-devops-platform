resource "aws_route53_record" "insureme" {
  zone_id = var.route53_zone_id
  name    = var.application_domain
  type    = "A"

  alias {
    name                   = var.alb_dns_name
    zone_id                = var.alb_zone_id
    evaluate_target_health = true
  }
}
