package com.stockmaster;

import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.text.Editable;
import android.text.TextWatcher;
import android.view.View;
import android.view.inputmethod.InputMethodManager;
import android.widget.EditText;
import android.widget.ImageButton;
import android.widget.TextView;

import androidx.appcompat.app.AppCompatActivity;
import androidx.core.graphics.Insets;
import androidx.core.view.ViewCompat;
import androidx.core.view.WindowCompat;
import androidx.core.view.WindowInsetsCompat;
import androidx.recyclerview.widget.LinearLayoutManager;
import androidx.recyclerview.widget.RecyclerView;

import com.google.android.material.bottomnavigation.BottomNavigationView;
import com.google.android.material.snackbar.Snackbar;

import java.util.Calendar;
import java.util.List;
import java.util.TimeZone;

public class mainscreen extends AppCompatActivity {

    private static final int MARKET_OPEN_MINUTE = 9 * 60 + 15;
    private static final int MARKET_CLOSE_MINUTE = 15 * 60 + 30;
    private static final long MARKET_STATUS_REFRESH_MS = 30_000L;

    private final Handler marketStatusHandler = new Handler(Looper.getMainLooper());
    private final Runnable marketStatusUpdater = new Runnable() {
        @Override
        public void run() {
            updateMarketStatus();
            marketStatusHandler.postDelayed(this, MARKET_STATUS_REFRESH_MS);
        }
    };

    private TextView marketStatusView;
    private EditText stockSearchInput;
    private StockAdapter stockAdapter;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        WindowCompat.enableEdgeToEdge(getWindow());
        setContentView(R.layout.mainscreen);

        View root = findViewById(R.id.main);
        ViewCompat.setOnApplyWindowInsetsListener(root, (view, insets) -> {
            Insets systemBars = insets.getInsets(WindowInsetsCompat.Type.systemBars());
            view.setPadding(systemBars.left, systemBars.top, systemBars.right, systemBars.bottom);
            return insets;
        });

        marketStatusView = findViewById(R.id.marketStatus);
        stockSearchInput = findViewById(R.id.stockSearchInput);
        setupStockList();
        setupSearch();
        setupBottomNavigation();
        setupNotifications();
    }

    @Override
    protected void onResume() {
        super.onResume();
        marketStatusHandler.removeCallbacks(marketStatusUpdater);
        marketStatusHandler.post(marketStatusUpdater);
    }

    @Override
    protected void onPause() {
        marketStatusHandler.removeCallbacks(marketStatusUpdater);
        super.onPause();
    }

    private void setupStockList() {
        List<StockItem> stocks = new MockStockRepository().getStocks();
        RecyclerView stockList = findViewById(R.id.stocksRecyclerView);
        stockList.setLayoutManager(new LinearLayoutManager(this));
        stockAdapter = new StockAdapter(this, stocks);
        stockList.setAdapter(stockAdapter);
        stockList.setHasFixedSize(true);
    }

    private void setupSearch() {
        stockSearchInput.addTextChangedListener(new TextWatcher() {
            @Override
            public void beforeTextChanged(CharSequence text, int start, int count, int after) {
            }

            @Override
            public void onTextChanged(CharSequence text, int start, int before, int count) {
            }

            @Override
            public void afterTextChanged(Editable editable) {
                stockAdapter.filter(editable == null ? "" : editable.toString());
            }
        });
    }

    private void setupBottomNavigation() {
        BottomNavigationView navigation = findViewById(R.id.homeBottomNavigation);
        navigation.setOnItemSelectedListener(item -> {
            int itemId = item.getItemId();
            if (itemId == R.id.nav_markets) {
                return true;
            }
            if (itemId == R.id.nav_search) {
                stockSearchInput.requestFocus();
                InputMethodManager inputMethodManager =
                        (InputMethodManager) getSystemService(INPUT_METHOD_SERVICE);
                if (inputMethodManager != null) {
                    inputMethodManager.showSoftInput(stockSearchInput, InputMethodManager.SHOW_IMPLICIT);
                }
                return false;
            }

            Snackbar.make(
                    findViewById(R.id.main),
                    getString(R.string.home_tab_coming_soon, item.getTitle()),
                    Snackbar.LENGTH_SHORT
            ).show();
            return false;
        });
        navigation.setSelectedItemId(R.id.nav_markets);
    }

    private void setupNotifications() {
        ImageButton notificationsButton = findViewById(R.id.btnNotifications);
        notificationsButton.setOnClickListener(v ->
                Snackbar.make(
                        findViewById(R.id.main),
                        R.string.home_notifications_coming_soon,
                        Snackbar.LENGTH_SHORT
                ).show());
    }

    private void updateMarketStatus() {
        Calendar istTime = Calendar.getInstance(TimeZone.getTimeZone("Asia/Kolkata"));
        int dayOfWeek = istTime.get(Calendar.DAY_OF_WEEK);
        boolean weekday = dayOfWeek >= Calendar.MONDAY && dayOfWeek <= Calendar.FRIDAY;
        int minuteOfDay = istTime.get(Calendar.HOUR_OF_DAY) * 60 + istTime.get(Calendar.MINUTE);
        boolean isOpen = weekday
                && minuteOfDay >= MARKET_OPEN_MINUTE
                && minuteOfDay < MARKET_CLOSE_MINUTE;

        marketStatusView.setText(isOpen ? R.string.home_market_open : R.string.home_market_closed);
        marketStatusView.setTextColor(getColor(
                isOpen ? R.color.signup_accent : R.color.signup_muted));
        marketStatusView.setBackgroundResource(
                isOpen ? R.drawable.home_market_open : R.drawable.home_market_closed);
    }
}
