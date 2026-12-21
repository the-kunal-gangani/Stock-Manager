package com.stockmaster;

import android.content.Context;
import android.content.res.ColorStateList;
import android.graphics.drawable.GradientDrawable;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.TextView;

import androidx.annotation.NonNull;
import androidx.core.content.ContextCompat;
import androidx.recyclerview.widget.RecyclerView;

import java.text.NumberFormat;
import java.util.ArrayList;
import java.util.Currency;
import java.util.List;
import java.util.Locale;

public final class StockAdapter extends RecyclerView.Adapter<StockAdapter.StockViewHolder> {

    private final Context context;
    private final List<StockItem> allStocks;
    private final List<StockItem> visibleStocks;
    private final NumberFormat inrFormat;

    public StockAdapter(Context context, List<StockItem> stocks) {
        this.context = context;
        allStocks = new ArrayList<>(stocks);
        visibleStocks = new ArrayList<>(stocks);
        inrFormat = NumberFormat.getCurrencyInstance(new Locale("en", "IN"));
        inrFormat.setCurrency(Currency.getInstance("INR"));
        inrFormat.setMinimumFractionDigits(2);
        inrFormat.setMaximumFractionDigits(2);
    }

    @NonNull
    @Override
    public StockViewHolder onCreateViewHolder(@NonNull ViewGroup parent, int viewType) {
        View itemView = LayoutInflater.from(parent.getContext())
                .inflate(R.layout.item_stock, parent, false);
        return new StockViewHolder(itemView);
    }

    @Override
    public void onBindViewHolder(@NonNull StockViewHolder holder, int position) {
        StockItem stock = visibleStocks.get(position);
        boolean positive = stock.getChangePercent() >= 0;
        int trendColor = ContextCompat.getColor(
                context, positive ? R.color.signup_accent : R.color.signup_error);
        int badgeColor = ContextCompat.getColor(
                context, positive ? R.color.stock_positive_background : R.color.stock_negative_background);

        holder.symbol.setText(stock.getSymbol());
        holder.company.setText(stock.getCompanyName());
        holder.price.setText(inrFormat.format(stock.getPriceInr()));
        holder.change.setText(String.format(Locale.US, "%+.2f%%", stock.getChangePercent()));
        holder.change.setTextColor(trendColor);
        holder.change.setBackgroundResource(R.drawable.stock_change_badge);
        holder.change.setBackgroundTintList(ColorStateList.valueOf(badgeColor));
        holder.sparkline.setTrendData(stock.getTrendPoints(), trendColor);
    }

    @Override
    public int getItemCount() {
        return visibleStocks.size();
    }

    public void filter(String query) {
        String normalizedQuery = query.trim().toLowerCase(Locale.ROOT);
        visibleStocks.clear();
        for (StockItem stock : allStocks) {
            if (normalizedQuery.isEmpty()
                    || stock.getSymbol().toLowerCase(Locale.ROOT).contains(normalizedQuery)
                    || stock.getCompanyName().toLowerCase(Locale.ROOT).contains(normalizedQuery)) {
                visibleStocks.add(stock);
            }
        }
        notifyDataSetChanged();
    }

    static final class StockViewHolder extends RecyclerView.ViewHolder {
        final TextView symbol;
        final TextView company;
        final TextView price;
        final TextView change;
        final SparklineView sparkline;

        StockViewHolder(@NonNull View itemView) {
            super(itemView);
            symbol = itemView.findViewById(R.id.tvStockSymbol);
            company = itemView.findViewById(R.id.tvStockCompany);
            price = itemView.findViewById(R.id.tvStockPrice);
            change = itemView.findViewById(R.id.tvStockChange);
            sparkline = itemView.findViewById(R.id.stockSparkline);
        }
    }
}
