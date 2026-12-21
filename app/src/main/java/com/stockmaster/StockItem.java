package com.stockmaster;

public final class StockItem {

    private final String symbol;
    private final String companyName;
    private final double priceInr;
    private final double changePercent;
    private final float[] trendPoints;

    public StockItem(
            String symbol,
            String companyName,
            double priceInr,
            double changePercent,
            float[] trendPoints
    ) {
        this.symbol = symbol;
        this.companyName = companyName;
        this.priceInr = priceInr;
        this.changePercent = changePercent;
        this.trendPoints = trendPoints.clone();
    }

    public String getSymbol() {
        return symbol;
    }

    public String getCompanyName() {
        return companyName;
    }

    public double getPriceInr() {
        return priceInr;
    }

    public double getChangePercent() {
        return changePercent;
    }

    public float[] getTrendPoints() {
        return trendPoints.clone();
    }
}
