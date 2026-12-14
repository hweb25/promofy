import type { Config } from "tailwindcss";

// Brand board: ink black for actions and text, Promofy blue (#2F6BFF, the
// logo colour) as the single accent, pale blue tints for big cards.
// Fills use primary-500 with white text; text on white uses primary-600.
// Every other accent palette used in the code (secondary, accent, blue,
// violet, tint) is remapped into ink/blue so nothing clashes.
const brand = {
  50: "#eef4ff",
  100: "#dde8ff",
  200: "#bcd3ff",
  300: "#8fb5ff",
  400: "#5c8fff",
  500: "#2f6bff",
  600: "#1f55e0",
  700: "#1a45b5",
  800: "#173a8f",
  900: "#142f6e",
};

const config: Config = {
  content: ["./src/**/*.{js,ts,jsx,tsx,mdx}"],
  theme: {
    extend: {
      colors: {
        primary: brand,
        // "Positive / confirm" = black pills, like the reference design
        secondary: {
          50: "#eef0f3",
          100: "#e1e4ea",
          400: "#363a42",
          500: "#111215",
          600: "#000000",
          700: "#111215",
        },
        accent: { 400: "#8fb5ff", 500: "#1a45b5" },
        blue: { 50: "#eef4ff", 500: "#2f6bff", 600: "#1f55e0" },
        violet: { 50: "#eef1f6", 500: "#5d6b82", 600: "#3a4558" },
        amber: { 50: "#fff7e6", 500: "#d98a00", 600: "#b26a00", 700: "#8a5200" },
        // Landing: navy ink that belongs to the brand blue
        navy: { 900: "#0F1B3D", 700: "#26365C", 600: "#4A5878" },
        tint: {
          peach: "#dde8ff",
          blush: "#eaf1ff",
          cream: "#f5f8ff",
          coral: "#b6ceff",
          sand: "#eceef2",
        },
        ink: {
          50: "#f5f6f8",
          100: "#eceef2",
          200: "#d9dde5",
          300: "#a3a9b5",
          400: "#838a97",
          500: "#5b616d",
          600: "#3d424b",
          700: "#272a31",
          800: "#1a1c21",
          900: "#111215",
          950: "#0a0a0c",
        },
      },
      fontFamily: {
        sans: ["var(--font-sans)", "Plus Jakarta Sans", "system-ui", "sans-serif"],
        serif: ["var(--font-serif)", "Instrument Serif", "Georgia", "serif"],
      },
      borderRadius: {
        "4xl": "2rem",
      },
      boxShadow: {
        soft: "0 1px 2px rgba(18,17,16,0.03), 0 2px 10px rgba(18,17,16,0.04)",
        lift: "0 10px 30px rgba(18,17,16,0.10)",
        glow: "0 6px 18px rgba(18,17,16,0.18)",
      },
      keyframes: {
        "mark-in": {
          "0%": { transform: "scaleX(0)" },
          "100%": { transform: "scaleX(1)" },
        },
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
        "ring-in": {
          "0%": { opacity: "0", transform: "translate(-50%, -50%) scale(0.35)" },
          "100%": { opacity: "1", transform: "translate(-50%, -50%) scale(1)" },
        },
        "note-in": {
          "0%": { opacity: "0", transform: "translateY(-14px) scale(0.97)" },
          "100%": { opacity: "1", transform: "translateY(0) scale(1)" },
        },
        // Three notifications take turns, 4 s each, on a 12 s loop.
        "note-cycle": {
          "0%": { opacity: "0", transform: "translateY(-18px) scale(0.96)" },
          "4%, 30%": { opacity: "1", transform: "translateY(0) scale(1)" },
          "35%, 100%": { opacity: "0", transform: "translateY(-10px) scale(0.98)" },
        },
        // A wave leaving her phone each time a notification lands.
        radar: {
          "0%": { opacity: "0", transform: "translate(-50%, -50%) scale(0.18)" },
          "8%": { opacity: "0.85" },
          "60%, 100%": { opacity: "0", transform: "translate(-50%, -50%) scale(1)" },
        },
        "ken-burns": {
          "0%": { transform: "scale(1)" },
          "100%": { transform: "scale(1.08)" },
        },
        float: {
          "0%, 100%": { transform: "translateY(0)" },
          "50%": { transform: "translateY(-6px)" },
        },
      },
      animation: {
        "fade-up": "fade-up 0.35s ease-out both",
        "mark-in": "mark-in 0.8s cubic-bezier(0.2, 0.8, 0.2, 1) 0.45s both",
        shimmer: "shimmer 1.4s linear infinite",
        "pop-in": "pop-in 0.25s ease-out both",
        "slide-in": "slide-in 0.3s ease-out both",
        "ring-in": "ring-in 0.9s cubic-bezier(0.2, 0.8, 0.2, 1) both",
        "note-in": "note-in 0.5s cubic-bezier(0.2, 0.9, 0.3, 1.2) both",
        "note-cycle": "note-cycle 12s cubic-bezier(0.2, 0.9, 0.3, 1) infinite both",
        radar: "radar 4s cubic-bezier(0.1, 0.6, 0.3, 1) infinite both",
        "ken-burns": "ken-burns 16s ease-in-out infinite alternate",
        float: "float 5s ease-in-out infinite",
      },
    },
  },
  plugins: [],
};
export default config;
