package com.stockmaster;

import android.content.Context;
import android.graphics.Canvas;
import android.graphics.Paint;
import android.graphics.Path;
import android.util.AttributeSet;
import android.view.View;

import androidx.annotation.ColorInt;

public class SparklineView extends View {

    private final Paint linePaint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Path linePath = new Path();
    private float[] values = new float[0];

    public SparklineView(Context context, AttributeSet attrs) {
        super(context, attrs);
        linePaint.setStyle(Paint.Style.STROKE);
        linePaint.setStrokeCap(Paint.Cap.ROUND);
        linePaint.setStrokeJoin(Paint.Join.ROUND);
        linePaint.setStrokeWidth(2f * getResources().getDisplayMetrics().density);
    }

    public void setTrendData(float[] trendPoints, @ColorInt int color) {
        values = trendPoints.clone();
        linePaint.setColor(color);
        invalidate();
    }

    @Override
    protected void onDraw(Canvas canvas) {
        super.onDraw(canvas);
        if (values.length < 2) {
            return;
        }

        float min = values[0];
        float max = values[0];
        for (float value : values) {
            min = Math.min(min, value);
            max = Math.max(max, value);
        }
        float range = Math.max(1f, max - min);
        float inset = linePaint.getStrokeWidth();
        float drawableWidth = Math.max(1f, getWidth() - inset * 2f);
        float drawableHeight = Math.max(1f, getHeight() - inset * 2f);

        linePath.reset();
        for (int i = 0; i < values.length; i++) {
            float x = inset + drawableWidth * i / (values.length - 1);
            float y = getHeight() - inset - ((values[i] - min) / range) * drawableHeight;
            if (i == 0) {
                linePath.moveTo(x, y);
            } else {
                linePath.lineTo(x, y);
            }
        }
        canvas.drawPath(linePath, linePaint);
    }
}
