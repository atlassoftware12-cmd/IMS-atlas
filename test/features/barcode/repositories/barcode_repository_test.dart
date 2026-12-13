import 'package:atlasims/core/error/failures.dart';
import 'package:atlasims/core/services/database_service.dart';
import 'package:atlasims/core/utils/barcode_utils.dart';
import 'package:atlasims/features/barcode/model/barcode_label_model.dart';
import 'package:atlasims/features/barcode/repositories/barcode_repository.dart';
import 'package:atlasims/features/barcode/repositories/label_export_service.dart';
import 'package:atlasims/features/product/model/product_model.dart';
import 'package:atlasims/features/product/repositories/product_local_data_source.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late DatabaseService dbService;
  late ProductLocalDataSource productDataSource;
  late BarcodeRepository barcodeRepository;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    dbService = DatabaseService(
      databaseFactory: databaseFactoryFfi,
      databasePathOverride: inMemoryDatabasePath,
    );
    await dbService.init();
    productDataSource = ProductLocalDataSourceImpl(dbService);
    barcodeRepository = BarcodeRepositoryImpl(
      databaseService: dbService,
      productDataSource: productDataSource,
    );
  });

  tearDown(() async {
    await dbService.close();
  });

  test('creates product with valid EAN-13 barcode and auto-generated SKU',
      () async {
    final result = await barcodeRepository.createProductWithGeneratedBarcode(
      name: 'Local Honey 250g',
      sellingPriceMinor: 45000,
      stockQuantity: 12,
      categoryId: 1,
      format: BarcodeFormatType.ean13,
    );

    expect(result.isRight(), isTrue);
    final created = result.getOrElse(() => throw StateError('expected right'));
    expect(created.sku, isNotNull);
    expect(created.barcode, isNotNull);
    expect(BarcodeUtils.isValidEan13(created.barcode!), isTrue);

    // Confirm it can be looked up directly via POS exact barcode lookup
    final fetched = await productDataSource.getProductByBarcode(created.barcode!);
    expect(fetched.id, created.id);
    expect(fetched.name, 'Local Honey 250g');
  });

  test('refuses to overwrite an existing product barcode', () async {
    final now = DateTime.now().toIso8601String();
    final existing = await productDataSource.createProduct(
      ProductModel(
        name: 'Pre-barcoded Item',
        barcode: '8901234567890',
        purchasePriceMinor: 5000,
        sellingPriceMinor: 6000,
        stockQuantity: 10,
        createdAt: now,
        updatedAt: now,
      ),
    );

    final result = await barcodeRepository.assignBarcodeToExistingProduct(
      productId: existing.id!,
      format: BarcodeFormatType.code128,
    );

    expect(result.isLeft(), isTrue);
    result.fold(
      (failure) => expect(failure, isA<ValidationFailure>()),
      (_) => fail('Expected ValidationFailure'),
    );
  });

  test('assigns unique Code 128 barcode to product without barcode', () async {
    final now = DateTime.now().toIso8601String();
    final loose = await productDataSource.createProduct(
      ProductModel(
        name: 'Loose Almonds',
        purchasePriceMinor: 90000,
        sellingPriceMinor: 110000,
        stockQuantity: 8,
        createdAt: now,
        updatedAt: now,
      ),
    );

    final assigned = await barcodeRepository.assignBarcodeToExistingProduct(
      productId: loose.id!,
      format: BarcodeFormatType.code128,
    );

    expect(assigned.isRight(), isTrue);
    final updated = assigned.getOrElse(() => throw StateError('expected right'));
    expect(updated.barcode, isNotNull);
    expect(BarcodeUtils.isValidCode128(updated.barcode!), isTrue);
  });

  test('generates multi-label PDF bytes without error', () async {
    const service = LabelExportService();
    final ean = BarcodeUtils.buildEan13('200000000001');
    final pdfBytes = await service.buildLabelsPdfBytes(
      BarcodeLabelData(
        storeName: 'ATLAS STORE',
        productName: 'Coca-Cola 500ml',
        priceText: 'Rs. 100',
        barcodeValue: ean,
        format: BarcodeFormatType.ean13,
        quantity: 26, // spans 2 A4 pages (24 per page)
      ),
    );

    expect(pdfBytes, isNotEmpty);
    // PDF magic header %PDF
    expect(String.fromCharCodes(pdfBytes.take(4)), '%PDF');
  });
}
