class SupabaseConfig {
  // TODO: Replace with your Supabase project URL and anon key
  // You can also load these from environment variables or a .env file
  static const String url = 'https://ehaxxktutpkjepecdogx.supabase.co';
  static const String anonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImVoYXh4a3R1dHBramVwZWNkb2d4Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3Njg0NDk3MjIsImV4cCI6MjA4NDAyNTcyMn0.KqRu93dbFr-0pBePhMFwDDgkzBJpkz_rHxP-VzFvyjg';
  
  // For production, consider using flutter_dotenv or similar
  // static String get url => dotenv.env['SUPABASE_URL'] ?? '';
  // static String get anonKey => dotenv.env['SUPABASE_ANON_KEY'] ?? '';
}
