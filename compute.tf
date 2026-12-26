data "aws_ssm_parameter" "al2023_ami" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

resource "aws_launch_template" "web" {
  name_prefix            = "${local.name}-web-"
  image_id               = data.aws_ssm_parameter.al2023_ami.value
  instance_type          = var.instance_type
  update_default_version = true
  user_data              = filebase64("${path.module}/user_data.sh")

  iam_instance_profile {
    arn = aws_iam_instance_profile.web.arn
  }

  # Without private subnets, public IPs give outbound access without a NAT gateway.
  # Either way, only the load balancer can connect in.
  network_interfaces {
    associate_public_ip_address = !var.enable_private_subnets
    security_groups             = [aws_security_group.web.id]
  }

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  block_device_mappings {
    device_name = "/dev/xvda"

    ebs {
      volume_type           = "gp3"
      volume_size           = 8
      encrypted             = true
      delete_on_termination = true
    }
  }

  # default_tags do not reach resources that the Auto Scaling group launches.
  tag_specifications {
    resource_type = "instance"
    tags          = merge(local.tags, { Name = "${local.name}-web" })
  }

  tag_specifications {
    resource_type = "volume"
    tags          = local.tags
  }
}

resource "aws_autoscaling_group" "web" {
  name_prefix         = "${local.name}-web-"
  min_size            = var.min_size
  max_size            = var.max_size
  vpc_zone_identifier = var.enable_private_subnets ? aws_subnet.private[*].id : aws_subnet.public[*].id
  target_group_arns   = [aws_lb_target_group.web.arn]

  health_check_type         = "ELB"
  health_check_grace_period = 180

  # Apply only succeeds once this many servers pass the load balancer health check.
  min_elb_capacity = var.min_size

  launch_template {
    id      = aws_launch_template.web.id
    version = aws_launch_template.web.latest_version
  }

  instance_refresh {
    strategy = "Rolling"

    preferences {
      min_healthy_percentage = 50
    }
  }

  dynamic "tag" {
    for_each = local.tags

    content {
      key                 = tag.key
      value               = tag.value
      propagate_at_launch = false
    }
  }

  # Servers need their internet route and permissions before the boot script runs.
  depends_on = [
    aws_route_table_association.public,
    aws_route_table_association.private,
    aws_vpc_security_group_egress_rule.web_https,
    aws_vpc_security_group_egress_rule.alb_to_web,
    aws_vpc_security_group_ingress_rule.web_from_alb,
    aws_iam_role_policy_attachment.ssm,
  ]
}

resource "aws_autoscaling_policy" "cpu" {
  name                   = "${local.name}-cpu"
  autoscaling_group_name = aws_autoscaling_group.web.name
  policy_type            = "TargetTrackingScaling"

  target_tracking_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ASGAverageCPUUtilization"
    }
    target_value = 60
  }
}
