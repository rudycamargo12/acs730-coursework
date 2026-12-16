resource "aws_cloudwatch_metric_alarm" "application_health" {
  alarm_name        = "${local.name}-application-health"
  alarm_description = "End-to-end frontend and Kubernetes API health for ${var.environment}"

  namespace   = "ACS730/FinalProject"
  metric_name = "ApplicationHealthy"

  dimensions = {
    Environment = var.environment
  }

  statistic           = "Minimum"
  period              = 60
  evaluation_periods  = 2
  datapoints_to_alarm = 2

  threshold           = 1
  comparison_operator = "LessThanThreshold"
  treat_missing_data  = "breaching"

  tags = merge(local.common_tags, {
    Name = "${local.name}-application-health"
  })
}
