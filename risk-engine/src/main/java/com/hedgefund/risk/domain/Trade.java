package com.hedgefund.risk.domain;

/**
 * Immutable trade record - perfect for FinTech.
 * Java Records handle hashCode/equals for partition hashing (GemFire).
 */
public record Trade(
    String tradeId,
    String symbol,
    String deskId,      // e.g., "DESK_A"
    double notional,    // price * quantity
    String status,      // NEW, PARTIAL, FILLED
    long timestamp
) {}
