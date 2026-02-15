package com.hedgefund.risk.web;

import com.hedgefund.risk.domain.Trade;
import com.hedgefund.risk.service.RiskService;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import javax.validation.Valid;

/**
 * REST API for trade ingestion (FIX/gRPC in production).
 * Validates requests and triggers real-time risk monitoring.
 */
@RestController
@RequestMapping("/api/trades")
public class TradeController {

    private static final Logger log = LoggerFactory.getLogger(TradeController.class);

    private final RiskService riskService;

    public TradeController(RiskService riskService) {
        this.riskService = riskService;
    }

    @PostMapping
    public ResponseEntity<Trade> upsertTrade(@Valid @RequestBody TradeRequest request) {
        Trade trade = new Trade(
            request.tradeId(),
            request.symbol(),
            request.deskId(),
            request.notional(),
            request.status(),
            System.currentTimeMillis()
        );
        riskService.upsertTrade(trade);
        log.info("Upserted trade {} | {} | {} | ${}", trade.tradeId(), trade.symbol(), trade.deskId(), trade.notional());
        return ResponseEntity.ok(trade);
    }

    @GetMapping
    public java.util.List<Trade> getAllTrades() {
        return riskService.getAllTrades();
    }

    @GetMapping("/{tradeId}")
    public ResponseEntity<Trade> getTrade(@PathVariable String tradeId) {
        return riskService.getTrade(tradeId)
            .map(ResponseEntity::ok)
            .orElse(ResponseEntity.notFound().build());
    }
}
