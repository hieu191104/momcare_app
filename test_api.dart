import 'dart:io';
import 'dart:convert';

void main() async {
  HttpClient client = HttpClient();
  client.badCertificateCallback = ((X509Certificate cert, String host, int port) => true);
  
  // Disable proxy for testing
  client.findProxy = (uri) => "DIRECT";

  try {
    HttpClientRequest request = await client.postUrl(Uri.parse('https://127.0.0.1:7269/api/Authentication/login'));
    request.headers.set('content-type', 'application/json');
    request.add(utf8.encode(json.encode({
      "userName": "colen1",
      "password": "string"
    })));

    HttpClientResponse response = await request.close();
    String reply = await response.transform(utf8.decoder).join();
    print('Status: ' + response.statusCode.toString());
    print('Reply: ' + reply);
  } catch (e) {
    print('Error: ' + e.toString());
  }
}
