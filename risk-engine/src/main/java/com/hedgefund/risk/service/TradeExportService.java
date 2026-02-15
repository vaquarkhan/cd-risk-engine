package com.hedgefund.risk.service;

import com.hedgefund.risk.config.RiskServiceAdapter;
import com.hedgefund.risk.domain.Trade;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardOpenOption;
import java.util.stream.Collectors;
import java.util.stream.StreamSupport;

/**
 * Exports trades to CSV for Spark sync.
 * Production: GemFire Connector reads directly from region.
 */
@Service
public class TradeExportService {

    private static final Logger log = LoggerFactory.getLogger(TradeExportService.class);
    private static final String CSV_HEADER = "tradeId,symbol,deskId,notional,status,timestamp\n";

    private final RiskServiceAdapter adapter;
    private final Path exportPath;

    public TradeExportService(RiskServiceAdapter adapter,
                              @Value("${risk.export.path:./data/hot_trades}") String exportPath) {
        this.adapter = adapter;
        this.exportPath = Path.of(exportPath);
    }

    @Scheduled(fixedRate = 5000)
    public void exportForSpark() {
        try {
            exportPath.getParent().toFile().mkdirs();
            var trades = adapter.values();
            var list = StreamSupport.stream(trades.spliterator(), false).toList();
            if (list.isEmpty()) return;

            String csv = list.stream()
                .map(t -> "%s,%s,%s,%.2f,%s,%d".formatted(
                    t.tradeId(), t.symbol(), t.deskId(), t.notional(), t.status(), t.timestamp()))
                .collect(Collectors.joining("\n"));

            Files.writeString(exportPath.resolve("trades.csv"), CSV_HEADER + csv,
                StandardOpenOption.CREATE, StandardOpenOption.TRUNCATE_EXISTING);
            log.debug("Exported {} trades for Spark sync", list.size());
        } catch (IOException e) {
            log.warn("Export failed: {}", e.getMessage());
        }
    }
}
