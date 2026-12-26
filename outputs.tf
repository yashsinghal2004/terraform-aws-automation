output "url" {
  description = "Address of the application. With HTTPS, point your domain at load_balancer_dns_name instead."
  value       = "http://${aws_lb.web.dns_name}"
}

output "load_balancer_dns_name" {
  description = "DNS name of the load balancer"
  value       = aws_lb.web.dns_name
}

output "autoscaling_group_name" {
  description = "Name of the web server Auto Scaling group"
  value       = aws_autoscaling_group.web.name
}
