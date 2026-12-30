
# Policy 1: Scale based on average CPU utilization
resource "aws_autoscaling_policy" "cpu_target_tracking" {
  name                   = "AWS_Project-CPU-Target-Tracking"
  autoscaling_group_name = aws_autoscaling_group.app.name
  policy_type            = "TargetTrackingScaling"

  target_tracking_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ASGAverageCPUUtilization"
    }

    target_value = 50.0
  }
}

# Policy 2: Scale based on ALB requests per target
resource "aws_autoscaling_policy" "request_target_tracking" {
  name                   = "AWS_Project-Request-Target-Tracking"
  autoscaling_group_name = aws_autoscaling_group.app.name
  policy_type            = "TargetTrackingScaling"

  target_tracking_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ALBRequestCountPerTarget"

      resource_label = "${aws_lb.app.arn_suffix}/${aws_lb_target_group.app.arn_suffix}"
    }

    target_value = 1000.0
  }
}
