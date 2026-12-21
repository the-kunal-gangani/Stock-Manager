package com.stockmaster;

import java.util.Arrays;
import java.util.Collections;
import java.util.List;

public final class MockStockRepository implements StockRepository {

    private final List<StockItem> stocks = Collections.unmodifiableList(Arrays.asList(
            new StockItem("RELIANCE", "Reliance Industries", 1423.50, 1.25,
                    new float[]{2, 3, 2.5f, 4, 3.5f, 5, 6, 7}),
            new StockItem("HDFCBANK", "HDFC Bank", 967.30, -0.42,
                    new float[]{7, 6.5f, 7, 5, 5.5f, 4, 4.5f, 3}),
            new StockItem("TCS", "Tata Consultancy Services", 3421.80, 0.76,
                    new float[]{3, 2, 4, 3.5f, 5, 4.5f, 6, 7}),
            new StockItem("TATAMOTORS", "Tata Motors", 712.45, -1.15,
                    new float[]{7, 6, 6.5f, 4, 5, 3, 3.5f, 2}),
            new StockItem("INFY", "Infosys", 1482.90, 0.28,
                    new float[]{2, 3, 2.5f, 4, 3, 4.5f, 5, 5.5f}),
            new StockItem("ICICIBANK", "ICICI Bank", 1248.30, 0.91,
                    new float[]{2, 2.5f, 4, 3.5f, 5, 4.5f, 6, 7}),
            new StockItem("SBIN", "State Bank of India", 812.60, -0.33,
                    new float[]{6, 7, 5.5f, 6, 4, 5, 3.5f, 4}),
            new StockItem("ITC", "ITC Limited", 434.15, 0.52,
                    new float[]{2, 3, 2.5f, 4, 4.5f, 4, 6, 7})
    ));

    @Override
    public List<StockItem> getStocks() {
        return stocks;
    }
}
