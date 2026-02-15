package com.hedgefund.risk.web;

import javax.validation.constraints.DecimalMin;
import javax.validation.constraints.NotBlank;
import javax.validation.constraints.Pattern;

/**
 * DTO for trade ingestion requests.
 * Validation ensures data integrity before persistence.
 */
public record TradeRequest(
    @NotBlank(message = "tradeId is required")
    String tradeId,

    @NotBlank(message = "symbol is required")
    @Pattern(regexp = "^[A-Z0-9.]{1,20}$", message = "symbol must be alphanumeric")
    String symbol,

    @NotBlank(message = "deskId is required")
    @Pattern(regexp = "^[A-Z0-9_]{1,50}$", message = "deskId must be alphanumeric")
    String deskId,

    @DecimalMin(value = "0", message = "notional must be non-negative")
    double notional,

    @NotBlank(message = "status is required")
    @Pattern(regexp = "^(NEW|PARTIAL|FILLED|CANCELLED)$", message = "status must be NEW, PARTIAL, FILLED, or CANCELLED")
    String status
) {}
