import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

void main() => runApp(const MaterialApp(debugShowCheckedModeBanner: false, home: Home()));

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  WebViewController? web;
  final tts = FlutterTts();

  @override
  void initState() {
    super.initState();
    start();
  }

  Future<void> start() async {
    await Permission.camera.request();
    final c = WebViewController(onPermissionRequest: (r) => r.grant());
    await c.setJavaScriptMode(JavaScriptMode.unrestricted);
    await (c.platform as AndroidWebViewController).setMediaPlaybackRequiresUserGesture(false);
    await c.addJavaScriptChannel('Speak', onMessageReceived: (m) async {
      final tamil = RegExp(r'[\u0B80-\u0BFF]').hasMatch(m.message);
      await tts.setLanguage(tamil ? 'ta-IN' : 'en-IN');
      await tts.speak(m.message);
    });
    var html = await rootBundle.loadString('assets/index.html');
    // Android WebView has no web speech, so use the phone's voice
    html = html.replaceFirst('</body>',
        r'<script type="module">document.getElementById("speak").onclick=()=>Speak.postMessage(document.getElementById("out").value);document.getElementById("mic").remove();</script></body>');
    await c.loadHtmlString(html, baseUrl: 'https://localhost/');
    setState(() => web = c);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: web == null
              ? const Center(child: CircularProgressIndicator())
              : WebViewWidget(controller: web!),
        ),
      );
}
