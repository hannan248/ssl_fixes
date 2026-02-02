import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'dart:io';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SSL Issue Test',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const MyHomePage(title: 'SSL Connection Test'),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});
  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  final TextEditingController _controller = TextEditingController(text: 'demo');
  String? _result;
  bool _isLoading = false;

  Future<String?> getTenantURL(String tenantCode) async {
    final url = 'https://notification.octabees.com/api/Common/GetTenantURL?TenantCode=$tenantCode';
    
    try {
      print('Creating Dio client with SSL bypass...');
      
      final dio = Dio(BaseOptions(
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        followRedirects: true,
        validateStatus: (status) => status! < 500,
      ));
      
      // Fix SSL certificate issue
      (dio.httpClientAdapter as IOHttpClientAdapter).createHttpClient = () {
        final client = HttpClient();
        
        // Accept all certificates
        client.badCertificateCallback = (X509Certificate cert, String host, int port) {
          print('Certificate check: $host:$port');
          return true; // Accept all certificates
        };
        
        return client;
      };
      
      print('Making request to: $url');
      
      final response = await dio.get(
        url,
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            'User-Agent': 'Flutter-App/1.0',
          },
        ),
      );
      
      print('Response received: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        return '✅ SUCCESS\n\n${response.data}';
      }
      return '❌ HTTP ${response.statusCode}\n\n${response.data}';
      
    } on DioException catch (e) {
      print('=== DioException ===');
      print('Type: ${e.type}');
      print('Message: ${e.message}');
      print('Error: ${e.error}');
      
      if (e.type == DioExceptionType.connectionTimeout) {
        return '⏱️ Connection Timeout\n\nServer not responding';
      } else if (e.type == DioExceptionType.connectionError) {
        return '❌ Connection Error\n\n${e.message}\n\n${e.error}';
      } else if (e.error is HandshakeException) {
        return '❌ SSL Handshake Error\n\n${e.error}\n\nTry without VPN or use different VPN';
      }
      return '❌ Error: ${e.message}\n\n${e.error}';
    } catch (e) {
      print('Unexpected error: $e');
      return '❌ Unexpected Error: $e';
    }
  }

  void _makeRequest() async {
    setState(() {
      _isLoading = true;
      _result = null;
    });

    final result = await getTenantURL(_controller.text);

    setState(() {
      _result = result;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              color: Colors.amber.shade50,
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      '⚠️ Important',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    SizedBox(height: 8),
                    Text(
                      '1. Enable VPN\n2. Wait 10 seconds\n3. Click the button below',
                      style: TextStyle(fontSize: 13),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Tenant URL Lookup',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _controller,
              decoration: const InputDecoration(
                labelText: 'Tenant Code',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.code),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _isLoading ? null : _makeRequest,
              icon: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.send),
              label: Text(_isLoading ? 'Testing...' : 'Get Tenant URL'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.all(16),
                backgroundColor: Colors.deepPurple,
                foregroundColor: Colors.white,
              ),
            ),
            const SizedBox(height: 24),
            if (_result != null)
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _result!.contains('SUCCESS')
                        ? Colors.green.shade50
                        : Colors.red.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _result!.contains('SUCCESS') ? Colors.green : Colors.red,
                      width: 2,
                    ),
                  ),
                  child: SingleChildScrollView(
                    child: SelectableText(
                      _result!,
                      style: const TextStyle(fontSize: 14, fontFamily: 'monospace'),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}