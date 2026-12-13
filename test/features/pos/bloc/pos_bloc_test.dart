import 'package:atlasims/core/error/failures.dart';
import 'package:atlasims/features/pos/bloc/pos/pos_bloc.dart';
import 'package:atlasims/features/pos/bloc/pos/pos_event.dart';
import 'package:atlasims/features/pos/bloc/pos/pos_state.dart';
import 'package:atlasims/features/pos/repositories/pos_repository.dart';
import 'package:atlasims/features/product/model/product_filter.dart';
import 'package:atlasims/features/product/model/product_model.dart';
import 'package:atlasims/features/product/repositories/product_repository.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockPosRepository extends Mock implements PosRepository {}

class MockProductRepository extends Mock implements ProductRepository {}

void main() {
  late MockPosRepository posRepository;
  late MockProductRepository productRepository;
  late ProductModel coke;

  setUpAll(() {
    registerFallbackValue(const ProductFilter());
  });

  setUp(() {
    posRepository = MockPosRepository();
    productRepository = MockProductRepository();
    const now = '2026-01-01T00:00:00Z';
    coke = const ProductModel(
      id: 1,
      name: 'Coke 500ml',
      barcode: '8901234567890',
      sellingPriceMinor: 10000,
      stockQuantity: 3,
      createdAt: now,
      updatedAt: now,
    );

    when(() => productRepository.getProducts(any()))
        .thenAnswer((_) async => Right([coke]));
  });

  test('protects against duplicate rapid camera scans while allowing later intentional scans',
      () async {
    var currentTime = DateTime(2026, 1, 1, 10, 0, 0);
    when(() => productRepository.getProductByBarcode('8901234567890'))
        .thenAnswer((_) async => Right(coke));

    final bloc = PosBloc(
      posRepository: posRepository,
      productRepository: productRepository,
      nowProvider: () => currentTime,
      scanDebounce: const Duration(milliseconds: 1500),
    );

    // 1st scan at t=0 -> adds quantity 1
    bloc.add(
      const PosBarcodeScannedEvent(
        '8901234567890',
        allowNegativeStock: false,
        fromCamera: true,
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(bloc.state.totalItems, 1);

    // Duplicate frame 400ms later -> ignored
    currentTime = currentTime.add(const Duration(milliseconds: 400));
    bloc.add(
      const PosBarcodeScannedEvent(
        '8901234567890',
        allowNegativeStock: false,
        fromCamera: true,
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(bloc.state.totalItems, 1);

    // Intentional second scan 2000ms later -> increments to 2
    currentTime = currentTime.add(const Duration(milliseconds: 2000));
    bloc.add(
      const PosBarcodeScannedEvent(
        '8901234567890',
        allowNegativeStock: false,
        fromCamera: true,
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(bloc.state.totalItems, 2);
    expect(bloc.state.cartItems.length, 1);
    expect(bloc.state.subtotalMinor, 20000);

    await bloc.close();
  });

  test('prevents exceeding stock limit unless allowNegativeStock is enabled',
      () async {
    when(() => productRepository.getProductByBarcode('8901234567890'))
        .thenAnswer((_) async => Right(coke)); // stock = 3

    final bloc = PosBloc(
      posRepository: posRepository,
      productRepository: productRepository,
    );

    bloc.add(const PosAddProductEvent(
      ProductModel(
        id: 1,
        name: 'Coke 500ml',
        sellingPriceMinor: 10000,
        stockQuantity: 2,
        createdAt: '2026-01-01',
        updatedAt: '2026-01-01',
      ),
      allowNegativeStock: false,
    ));
    bloc.add(
      const PosUpdateQuantityEvent(
        productId: 1,
        quantity: 3,
        allowNegativeStock: false,
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(bloc.state.totalItems, 1);
    expect(bloc.state.errorMessage, contains('Only 2'));

    await bloc.close();
  });

  test('sets unmatchedBarcode when scanned barcode is not in database',
      () async {
    when(() => productRepository.getProductByBarcode('9999999999999'))
        .thenAnswer(
      (_) async => const Left(NotFoundFailure('No product found')),
    );

    final bloc = PosBloc(
      posRepository: posRepository,
      productRepository: productRepository,
    );

    bloc.add(
      const PosBarcodeScannedEvent(
        '9999999999999',
        allowNegativeStock: false,
        fromCamera: false,
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(bloc.state.unmatchedBarcode, '9999999999999');
    expect(bloc.state.status, PosStatus.ready);

    await bloc.close();
  });
}
