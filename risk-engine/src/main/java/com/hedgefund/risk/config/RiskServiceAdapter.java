package com.hedgefund.risk.config;

import com.hedgefund.risk.domain.Trade;
import com.hedgefund.risk.service.RiskMonitorService;

/**
 * Adapter that wraps trade store and triggers risk monitoring on put.
 */
public class RiskServiceAdapter {

    private final InMemoryTradeStore.TradeStore store;
    private final RiskMonitorService riskMonitor;

    public RiskServiceAdapter(InMemoryTradeStore.TradeStore store, RiskMonitorService riskMonitor) {
        this.store = store;
        this.riskMonitor = riskMonitor;
    }

    public void put(String key, Trade trade) {
        store.put(key, trade);
        riskMonitor.onTradeUpserted(trade);
    }

    public java.util.Optional<Trade> get(String key) {
        return store.get(key);
    }

    public Iterable<Trade> values() {
        return store.values();
    }
}

