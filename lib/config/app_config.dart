class AppConfig {
  // API Keys
  static const String geminiApiKey = "AIzaSyAwbnU6Em7jEIFmewSCPTTpYFQk6z-Z_s4";
  static const String giphyApiKey = "GlVGYHkr3WSBnllca54iNt0yFbjz7L65";
  
  // Supabase Configuration
  static const String supabaseUrl = "https://olnitlxubbipzoyhdgnd.supabase.co";
  static const String supabaseAnonKey = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im9sbml0bHh1YmJpcHpveWhkZ25kIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjQwOTMyODgsImV4cCI6MjA3OTY2OTI4OH0.5KRTMsrML_dqe5E6uWXfyaEnnKWe4ZpYXPzNLq_Vnw4";
  
  // Function Settings
  static const bool useLocalFunctions = true;
  static const String activeUrl = supabaseUrl;

  // Sign Language Translator Backend (FastAPI running locally on port 8008)
  // Windows desktop / Web  → http://localhost:8008
  // Android emulator       → http://10.0.2.2:8008
  // Android real device    → http://<your-LAN-IP>:8008
  static const String translatorBaseUrl = "http://localhost:8008";
}
