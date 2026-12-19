import 'package:flutter_test/flutter_test.dart';

import 'package:vision_assist_app/core/config/api_config.dart';

void main() {
  group('ApiConfig', () {
    test(
      'provides Android emulator default URL and expected endpoints/limits',
      () {
        final config = ApiConfig.fromEnvironment();

        expect(config.baseUrl, 'http://10.0.2.2:8000');
        expect(config.normalizedBaseUrl, 'http://10.0.2.2:8000');
        expect(config.healthEndpoint, '/health');
        expect(config.analyzeEndpoint, '/analyze');
        expect(config.analyzeFileField, 'file');
        expect(config.healthUri.toString(), 'http://10.0.2.2:8000/health');
        expect(config.analyzeUri.toString(), 'http://10.0.2.2:8000/analyze');

        expect(config.maxUploadSizeBytes, 10 * 1024 * 1024);
        expect(config.maxImageWidth, 8192);
        expect(config.maxImageHeight, 8192);
        expect(config.maxImagePixels, 25000000);
        expect(
          config.allowedMimeTypes,
          containsAll(<String>[
            'image/jpeg',
            'image/jpg',
            'image/png',
            'image/webp',
          ]),
        );

        expect(config.connectTimeout, const Duration(seconds: 10));
        expect(config.sendTimeout, const Duration(seconds: 30));
        expect(config.receiveTimeout, const Duration(seconds: 210));
      },
    );

    test('supports custom LAN base URL and normalizes trailing slashes', () {
      const lanConfig = ApiConfig(baseUrl: 'http://192.168.1.50:8000///');

      expect(lanConfig.normalizedBaseUrl, 'http://192.168.1.50:8000');
      expect(lanConfig.healthUri.toString(), 'http://192.168.1.50:8000/health');
      expect(
        lanConfig.analyzeUri.toString(),
        'http://192.168.1.50:8000/analyze',
      );
    });

    test(
      'validates custom backend URLs and enforces HTTPS when disallowed',
      () {
        expect(ApiConfig.validateCustomBaseUrl(null, allowHttp: true), isNull);
        expect(ApiConfig.validateCustomBaseUrl('  ', allowHttp: true), isNull);
        expect(
          ApiConfig.validateCustomBaseUrl('ftp://host:8000', allowHttp: true),
          isNull,
        );
        expect(
          ApiConfig.validateCustomBaseUrl('http://', allowHttp: true),
          isNull,
        );
        expect(
          ApiConfig.validateCustomBaseUrl(
            'http://192.168.1.50:8000///',
            allowHttp: true,
          ),
          'http://192.168.1.50:8000',
        );
        expect(
          ApiConfig.validateCustomBaseUrl(
            'http://192.168.1.50:8000',
            allowHttp: false,
          ),
          isNull,
        );
        expect(
          ApiConfig.validateCustomBaseUrl(
            'https://vision.example.com/',
            allowHttp: false,
          ),
          'https://vision.example.com',
        );
      },
    );

    test(
      'validates custom backend URLs and enforces HTTPS when disallowed',
      () {
        expect(ApiConfig.validateCustomBaseUrl(null, allowHttp: true), isNull);
        expect(ApiConfig.validateCustomBaseUrl('  ', allowHttp: true), isNull);
        expect(
          ApiConfig.validateCustomBaseUrl('ftp://host:8000', allowHttp: true),
          isNull,
        );
        expect(
          ApiConfig.validateCustomBaseUrl('http://', allowHttp: true),
          isNull,
        );
        expect(
          ApiConfig.validateCustomBaseUrl(
            'http://192.168.1.50:8000///',
            allowHttp: true,
          ),
          'http://192.168.1.50:8000',
        );
        expect(
          ApiConfig.validateCustomBaseUrl(
            'http://192.168.1.50:8000',
            allowHttp: false,
          ),
          isNull,
        );
        expect(
          ApiConfig.validateCustomBaseUrl(
            'https://vision.example.com/',
            allowHttp: false,
          ),
          'https://vision.example.com',
        );
      },
    );
  });
}
