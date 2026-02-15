package com.hedgefund.risk.config;

import com.hedgefund.risk.domain.Trade;
import com.hedgefund.risk.service.RiskMonitorService;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

/**
 * Trade store adapter - uses in-memory store for local demo.
 * Production: use GemFire/Geode with @EnableEntityDefinedRegions.
 */

@Configuration
public class GemFireConfig {

    @Bean
    public RiskServiceAdapter riskServiceAdapter(
            InMemoryTradeStore.TradeStore tradeStore,
            RiskMonitorService riskMonitor) {
        return new RiskServiceAdapter(tradeStore, riskMonitor);
    }
}
