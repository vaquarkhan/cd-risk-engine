package com.hedgefund.risk.service;

import com.hedgefund.risk.config.RiskServiceAdapter;
import com.hedgefund.risk.domain.Trade;
import org.springframework.stereotype.Service;

import java.util.Optional;

/**
 * Risk Service - upserts trade state (Hot Storage).
 * Local: in-memory. Production: GemFire.
 */
@Service
public class RiskService {

    private final RiskServiceAdapter adapter;

    public RiskService(RiskServiceAdapter adapter) {
        this.adapter = adapter;
    }

    public void upsertTrade(Trade trade) {
        adapter.put(trade.tradeId(), trade);
    }

    public Optional<Trade> getTrade(String tradeId) {
        return adapter.get(tradeId);
    }

    public java.util.List<Trade> getAllTrades() {
        return java.util.stream.StreamSupport.stream(adapter.values().spliterator(), false)
            .toList();
    }
}
