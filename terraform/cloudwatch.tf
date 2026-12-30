
# CloudWatch Dashboard
resource "aws_cloudwatch_dashboard" "app" {
  dashboard_name = "AWS-Project-Monitoring"

  dashboard_body = jsonencode({
    widgets = [

      # EC2 CPU Utilization
      {
        type   = "metric"
        x      = 0
        y      = 0
        width  = 12
        height = 6

        properties = {
          title  = "EC2 Average CPU Utilization"
          region = var.aws_region

          metrics = [
            [
              "AWS/EC2",
              "CPUUtilization",
              "AutoScalingGroupName",
              aws_autoscaling_group.app.name,
              {
                stat = "Average"
              }
            ]
          ]

          period = 300
          view   = "timeSeries"
        }
      },

      # ALB Request Count
      {
        type   = "metric"
        x      = 12
        y      = 0
        width  = 12
        height = 6

        properties = {
          title  = "Application Load Balancer Requests"
          region = var.aws_region

          metrics = [
            [
              "AWS/ApplicationELB",
              "RequestCount",
              "LoadBalancer",
              aws_lb.app.arn_suffix,
              {
                stat = "Sum"
              }
            ]
          ]

          period = 60
          view   = "timeSeries"
        }
      },

      # Target Response Time
      {
        type   = "metric"
        x      = 0
        y      = 6
        width  = 12
        height = 6

        properties = {
          title  = "ALB Target Response Time"
          region = var.aws_region

          metrics = [
            [
              "AWS/ApplicationELB",
              "TargetResponseTime",
              "LoadBalancer",
              aws_lb.app.arn_suffix,
              {
                stat = "Average"
              }
            ]
          ]

          period = 60
          view   = "timeSeries"
        }
      },

      # Healthy Targets
      {
        type   = "metric"
        x      = 12
        y      = 6
        width  = 12
        height = 6

        properties = {
          title  = "Healthy and Unhealthy Targets"
          region = var.aws_region

          metrics = [
            [
              "AWS/ApplicationELB",
              "HealthyHostCount",
              "TargetGroup",
              aws_lb_target_group.app.arn_suffix,
              "LoadBalancer",
              aws_lb.app.arn_suffix
            ],
            [
              ".",
              "UnHealthyHostCount",
              ".",
              ".",
              ".",
              "."
            ]
          ]

          period = 60
          view   = "timeSeries"
        }
      }
    ]
  })
}
resource "aws_cloudwatch_metric_alarm" "high_cpu" {
  alarm_name        = "AWS_Project-High-CPU"
  alarm_description = "Triggers when average EC2 CPU exceeds 70% for 10 minutes."

  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  datapoints_to_alarm = 2
  period              = 300
  statistic           = "Average"
  threshold           = 70

  namespace   = "AWS/EC2"
  metric_name = "CPUUtilization"

  dimensions = {
    AutoScalingGroupName = aws_autoscaling_group.app.name
  }

  treat_missing_data = "notBreaching"

  alarm_actions = [aws_sns_topic.alerts.arn]

  tags = {
    Name = "AWS_Project-High-CPU-Alarm"
  }
}

resource "aws_sns_topic" "alerts" {
  name = "AWS-Project-Alerts"

  tags = {
    Name = "AWS_Project-SNS-Alerts"
  }
}

resource "aws_sns_topic_subscription" "email_alerts" {
  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "email"
  endpoint  = var.notification_email
}

resource "aws_cloudwatch_metric_alarm" "unhealthy_targets" {
  alarm_name        = "AWS_Project-Unhealthy-Targets"
  alarm_description = "Triggers when the ALB reports unhealthy application targets."

  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 2
  datapoints_to_alarm = 2
  period              = 300
  statistic           = "Average"
  threshold           = 1

  namespace   = "AWS/ApplicationELB"
  metric_name = "UnHealthyHostCount"

  dimensions = {
    TargetGroup  = aws_lb_target_group.app.arn_suffix
    LoadBalancer = aws_lb.app.arn_suffix
  }

  treat_missing_data = "notBreaching"

  alarm_actions = [aws_sns_topic.alerts.arn]

  tags = {
    Name = "AWS_Project-Unhealthy-Targets-Alarm"
  }
}
