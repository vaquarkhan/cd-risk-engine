package com.hedgefund.risk.service;

import com.hedgefund.risk.domain.Trade;

import java.time.Instant;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.concurrent.CopyOnWriteArrayList;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Component;

/**
 * Hot Path: Continuous Risk Monitoring.
 * Fires when a trade exceeds $10M in exposure.
 *
 * PRODUCTION (GemFire): Use @ContinuousQuery with OQL on /Trades region.
 */
@Component
public class RiskMonitorService {

    private static final Logger log = LoggerFactory.getLogger(RiskMonitorService.class);
    private static final double RISK_LIMIT = 10_000_000.00;

    private final List<RiskAlert> alerts = new CopyOnWriteArrayList<>();

    public void onTradeUpserted(Trade trade) {
        checkRiskBreach(trade);
    }

    private void checkRiskBreach(Trade trade) {
        if (trade != null && trade.notional() > RISK_LIMIT && "FILLED".equals(trade.status())) {
            String msg = String.format("Desk %s exceeded limits with Trade %s ($%,.2f)",
                trade.deskId(), trade.tradeId(), trade.notional());
            log.error(" CRITICAL: " + msg);
            System.err.println(" CRITICAL: " + msg);
            alerts.add(new RiskAlert(trade.tradeId(), trade.deskId(), trade.notional(), Instant.now()));
        }
    }

    public List<RiskAlert> getAlerts() {
        return Collections.unmodifiableList(new ArrayList<>(alerts));
    }

    public record RiskAlert(String tradeId, String deskId, double notional, Instant timestamp) {}
}
