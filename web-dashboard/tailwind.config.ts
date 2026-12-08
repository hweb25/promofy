import type { Config } from "tailwindcss";

// Palette mirrors the Promofy mobile app (mobile/lib/config/theme.dart):
// orange-red primary, green for confirm/CTA, deep violet-ink text.
const config: Config = {
  content: ["./src/**/*.{js,ts,jsx,tsx,mdx}"],
  theme: {
    extend: {
      colors: {
        primary: {
          50: "#fff3ef",
          100: "#ffe1d8",
          200: "#ffc0ae",
          300: "#ff9a80",
          400: "#ff7a52",
          500: "#ff441f",
          600: "#e8340f",
          700: "#c9300a",
          800: "#9e2709",
          900: "#7a1f08",
        },
        secondary: {
          50: "#e8fbf2",
          100: "#c6f4de",
          400: "#2fd388",
          500: "#00c26e",
          600: "#00a35c",
          700: "#00824a",
        },
        accent: {
          400: "#ffa866",
          500: "#ff8a3d",
        },
        ink: {
          50: "#f6f6f9",
          100: "#edeaf5",
          200: "#dcd8e8",
          300: "#ada7c0",
          400: "#8a84a0",
          500: "#5e5878",
          600: "#433d5c",
          700: "#2c2645",
          800: "#1c1730",
          900: "#110e22",
          950: "#0b0918",
        },
      },
      fontFamily: {
        sans: ["Poppins", "system-ui", "sans-serif"],
      },
      boxShadow: {
        soft: "0 1px 2px rgba(17,14,34,0.04), 0 4px 16px rgba(17,14,34,0.06)",
        lift: "0 8px 30px rgba(17,14,34,0.12)",
        glow: "0 8px 24px rgba(255,68,31,0.35)",
      },
      keyframes: {
        "fade-up": {
          "0%": { opacity: "0", transform: "translateY(8px)" },
          "100%": { opacity: "1", transform: "translateY(0)" },
        },
        shimmer: {
          "0%": { backgroundPosition: "-400px 0" },
          "100%": { backgroundPosition: "400px 0" },
        },
        "pop-in": {
          "0%": { opacity: "0", transform: "scale(0.92)" },
          "100%": { opacity: "1", transform: "scale(1)" },
        },
        "slide-in": {
          "0%": { transform: "translateX(100%)" },
          "100%": { transform: "translateX(0)" },
        },
      },
      animation: {
        "fade-up": "fade-up 0.35s ease-out both",
        shimmer: "shimmer 1.4s linear infinite",
        "pop-in": "pop-in 0.25s ease-out both",
        "slide-in": "slide-in 0.3s ease-out both",
      },
    },
  },
  plugins: [],
};
export default config;
