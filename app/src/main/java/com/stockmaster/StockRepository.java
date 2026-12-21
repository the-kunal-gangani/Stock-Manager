package com.stockmaster;

import java.util.List;

public interface StockRepository {
    List<StockItem> getStocks();
}
