package com.stockmaster;

import android.content.Intent;
import android.os.Bundle;
import android.text.Editable;
import android.text.TextWatcher;
import android.view.View;
import android.widget.ProgressBar;
import android.widget.TextView;

import androidx.activity.EdgeToEdge;
import androidx.appcompat.app.AppCompatActivity;
import androidx.core.graphics.Insets;
import androidx.core.view.ViewCompat;
import androidx.core.view.WindowInsetsCompat;
import androidx.core.view.WindowInsetsControllerCompat;

import com.google.android.material.button.MaterialButton;
import com.google.android.material.snackbar.Snackbar;
import com.google.android.material.textfield.TextInputEditText;
import com.google.android.material.textfield.TextInputLayout;

public class forgetpassword extends AppCompatActivity {

    private TextInputLayout emailLayout;
    private TextInputEditText emailInput;
    private MaterialButton sendLinkButton;
    private ProgressBar progressBar;
    private boolean isSubmitting;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        EdgeToEdge.enable(this);
        WindowInsetsControllerCompat insetsController =
                new WindowInsetsControllerCompat(getWindow(), getWindow().getDecorView());
        insetsController.setAppearanceLightStatusBars(false);
        insetsController.setAppearanceLightNavigationBars(false);
        setContentView(R.layout.forgetpassword);

        View root = findViewById(R.id.main);
        ViewCompat.setOnApplyWindowInsetsListener(root, (view, insets) -> {
            Insets systemBars = insets.getInsets(WindowInsetsCompat.Type.systemBars());
            view.setPadding(systemBars.left, systemBars.top, systemBars.right, systemBars.bottom);
            return insets;
        });

        emailLayout = findViewById(R.id.tilForgotEmail);
        emailInput = findViewById(R.id.etForgotEmail);
        sendLinkButton = findViewById(R.id.btnForgot);
        progressBar = findViewById(R.id.forgotProgress);

        emailInput.addTextChangedListener(new TextWatcher() {
            @Override
            public void beforeTextChanged(CharSequence text, int start, int count, int after) {
            }

            @Override
            public void onTextChanged(CharSequence text, int start, int before, int count) {
            }

            @Override
            public void afterTextChanged(Editable editable) {
                emailLayout.setError(null);
            }
        });

        sendLinkButton.setOnClickListener(v -> submitResetRequest());
        findViewById(R.id.btnBack).setOnClickListener(v -> navigateToLogin());
        TextView signInLink = findViewById(R.id.tvReturnToLogin);
        signInLink.setOnClickListener(v -> navigateToLogin());
    }

    private void submitResetRequest() {
        if (isSubmitting) {
            return;
        }

        emailLayout.setError(null);
        String email = textOf(emailInput).trim();
        if (email.isEmpty()) {
            showEmailError(R.string.forgot_error_email_required);
            return;
        }
        if (!android.util.Patterns.EMAIL_ADDRESS.matcher(email).matches()) {
            showEmailError(R.string.login_error_email_invalid);
            return;
        }

        setSubmitting(true);
        requestPasswordReset(email, new ResetCallback() {
            @Override
            public void onSuccess() {
                runOnUiThread(() -> {
                    if (isFinishing() || isDestroyed()) {
                        return;
                    }
                    setSubmitting(false);
                    showMessage(getString(R.string.forgot_success));
                });
            }

            @Override
            public void onError(String message) {
                runOnUiThread(() -> {
                    if (isFinishing() || isDestroyed()) {
                        return;
                    }
                    setSubmitting(false);
                    showMessage(message);
                });
            }
        });
    }

    private void requestPasswordReset(String email, ResetCallback callback) {
        // Replace this placeholder with the Firebase Auth or backend reset-link request.
        callback.onError(getString(R.string.forgot_error_service_unavailable));
    }

    private void setSubmitting(boolean submitting) {
        isSubmitting = submitting;
        sendLinkButton.setEnabled(!submitting);
        sendLinkButton.setText(submitting ? R.string.forgot_sending : R.string.forgot_send_link);
        progressBar.setVisibility(submitting ? View.VISIBLE : View.GONE);
    }

    private void showEmailError(int messageId) {
        emailLayout.setError(getString(messageId));
        emailInput.requestFocus();
    }

    private void showMessage(String message) {
        Snackbar snackbar = Snackbar.make(findViewById(R.id.main), message, Snackbar.LENGTH_LONG);
        snackbar.setBackgroundTint(getColor(R.color.signup_surface));
        snackbar.setTextColor(getColor(R.color.signup_text));
        snackbar.show();
    }

    private String textOf(TextInputEditText input) {
        Editable editable = input.getText();
        return editable == null ? "" : editable.toString();
    }

    private void navigateToLogin() {
        Intent intent = new Intent(this, LoginActivity.class);
        intent.addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP | Intent.FLAG_ACTIVITY_SINGLE_TOP);
        startActivity(intent);
        finish();
    }

    private interface ResetCallback {
        void onSuccess();

        void onError(String message);
    }
}
