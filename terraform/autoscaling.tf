
# Auto Scaling Group
resource "aws_autoscaling_group" "app" {
  name             = "AWS_Project-App-ASG"
  min_size         = 2
  desired_capacity = 2
  max_size         = 3

  vpc_zone_identifier = aws_subnet.private[*].id

  target_group_arns = [
    aws_lb_target_group.app.arn
  ]

  health_check_type         = "ELB"
  health_check_grace_period = 300

  launch_template {
    id      = aws_launch_template.app.id
    version = "$Latest"
  }

  tag {
    key                 = "Name"
    value               = "AWS_Project-ASG-Instance"
    propagate_at_launch = true
  }

  tag {
    key                 = "Environment"
    value               = "Learning"
    propagate_at_launch = true
  }

  lifecycle {
    create_before_destroy = true
  }
}
