package com.hedgefund.risk.config;

import com.hedgefund.risk.domain.Trade;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

import java.util.Map;
import java.util.Optional;
import java.util.concurrent.ConcurrentHashMap;

/**
 * In-memory trade store for local demo (replaces Geode when excluded).
 * Simulates hot path behavior for screenshots.
 */
@Configuration
public class InMemoryTradeStore {

    private final TradeStore store = new TradeStore() {
            private final Map<String, Trade> map = new ConcurrentHashMap<>();

            @Override
            public void put(String key, Trade trade) {
                map.put(key, trade);
            }

            @Override
            public Optional<Trade> get(String key) {
                return Optional.ofNullable(map.get(key));
            }

            @Override
            public Iterable<Trade> values() {
                return map.values();
            }
        };

    @Bean
    public TradeStore tradeStore() {
        return store;
    }

    public interface TradeStore {
        void put(String key, Trade trade);
        Optional<Trade> get(String key);
        Iterable<Trade> values();
    }
}
