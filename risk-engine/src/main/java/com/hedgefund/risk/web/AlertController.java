package com.hedgefund.risk.web;

import com.hedgefund.risk.service.RiskMonitorService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/api/alerts")
public class AlertController {

    private final RiskMonitorService riskMonitor;

    public AlertController(RiskMonitorService riskMonitor) {
        this.riskMonitor = riskMonitor;
    }

    @GetMapping
    public List<RiskMonitorService.RiskAlert> getAlerts() {
        return riskMonitor.getAlerts();
    }
}
