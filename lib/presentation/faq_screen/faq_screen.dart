import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FaqScreen extends StatefulWidget {
  const FaqScreen({super.key});

  @override
  State<FaqScreen> createState() => _FaqScreenState();
}

class _FaqScreenState extends State<FaqScreen> {
  late final SupabaseClient _supabase;
  late Future<List<Map<String, dynamic>>> _faqFuture;

  @override
  void initState() {
    super.initState();
    _supabase = Supabase.instance.client;
    _faqFuture = _fetchFaqs();
  }

  Future<List<Map<String, dynamic>>> _fetchFaqs() async {
    final response = await _supabase
        .from('faqs')
        .select('id, question, answer')
        .order('id', ascending: true);
    return List<Map<String, dynamic>>.from(response);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('FAQ')),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _faqFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          final faqs = snapshot.data ?? [];
          if (faqs.isEmpty) {
            return const Center(child: Text('No FAQs available.'));
          }
          return ListView.builder(
            itemCount: faqs.length,
            itemBuilder: (context, index) {
              final faq = faqs[index];
              return ExpansionTile(
                title: Text(faq['question'] ?? ''),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Text(faq['answer'] ?? ''),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}