import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_poc/models/auth_tokens.dart';
import 'package:flutter_poc/models/cart.dart';
import 'package:flutter_poc/models/cart_item.dart';
import 'package:flutter_poc/models/cart_line_request.dart';
import 'package:flutter_poc/models/product.dart';
import 'package:flutter_poc/models/product_list_result.dart';
import 'package:flutter_poc/models/user.dart';

void main() {
  group('User', () {
    test('fromJson reads a real /auth/login response', () {
      // Captured from a live call to https://dummyjson.com/auth/login.
      final json = {
        "accessToken": "token",
        "refreshToken": "refresh",
        "id": 1,
        "username": "emilys",
        "email": "emily.johnson@x.dummyjson.com",
        "firstName": "Emily",
        "lastName": "Johnson",
        "gender": "female",
        "image": "https://dummyjson.com/icon/emilys/128",
      };

      final user = User.fromJson(json);

      expect(user.id, 1);
      expect(user.username, 'emilys');
      expect(user.email, 'emily.johnson@x.dummyjson.com');
    });
  });

  group('AuthTokens', () {
    test('fromJson reads accessToken and refreshToken', () {
      final tokens = AuthTokens.fromJson({'accessToken': 'a', 'refreshToken': 'b'});
      expect(tokens.accessToken, 'a');
      expect(tokens.refreshToken, 'b');
    });
  });

  group('Product', () {
    test('fromJson reads a real /products list item', () {
      final json = {
        "id": 167,
        "title": "300 Touring",
        "description": "The 300 Touring is a stylish sedan.",
        "category": "vehicle",
        "price": 28999.99,
        "discountPercentage": 3.98,
        "rating": 4.05,
        "stock": 54,
        "brand": "Chrysler",
        "thumbnail": "https://cdn.dummyjson.com/thumb.webp",
        "images": ["https://cdn.dummyjson.com/1.webp"],
      };

      final product = Product.fromJson(json);

      expect(product.id, 167);
      expect(product.price, 28999.99);
      expect(product.images, ['https://cdn.dummyjson.com/1.webp']);
    });

    test('fromJson falls back to Generic when brand is missing', () {
      final json = {
        "id": 1,
        "title": "Kiwi",
        "description": "Fresh",
        "category": "groceries",
        "price": 2.0,
        "discountPercentage": 0,
        "rating": 4,
        "stock": 10,
        "thumbnail": "x",
        "images": [],
      };

      expect(Product.fromJson(json).brand, 'Generic');
    });

    test('discountedPrice applies the discount percentage', () {
      const product = Product(
        id: 1,
        title: 't',
        description: 'd',
        category: 'c',
        price: 100,
        discountPercentage: 10,
        rating: 4,
        stock: 1,
        brand: 'b',
        thumbnail: 't',
        images: [],
      );

      expect(product.discountedPrice, 90);
    });
  });

  group('ProductListResult', () {
    test('fromJson reads products, total, skip and limit', () {
      final json = {
        'products': [
          {
            "id": 1,
            "title": "A",
            "description": "d",
            "category": "c",
            "price": 1.0,
            "discountPercentage": 0,
            "rating": 1,
            "stock": 1,
            "thumbnail": "t",
            "images": [],
          }
        ],
        'total': 194,
        'skip': 0,
        'limit': 1,
      };

      final result = ProductListResult.fromJson(json);

      expect(result.products, hasLength(1));
      expect(result.total, 194);
    });
  });

  group('CartItem', () {
    test('fromJson reads the discountedPrice field returned by add/update calls', () {
      // Captured from a live POST to /carts/add.
      final json = {
        "id": 1,
        "title": "Essence Mascara Lash Princess",
        "price": 9.99,
        "quantity": 2,
        "total": 19.98,
        "discountPercentage": 10.48,
        "discountedPrice": 18,
        "thumbnail": "https://cdn.dummyjson.com/thumb.webp",
      };

      final item = CartItem.fromJson(json);

      expect(item.productId, 1);
      expect(item.discountedTotal, 18);
    });

    test('fromJson falls back to discountedTotal when that key is used instead', () {
      // A plain GET on a cart returns this same value under a different key.
      final json = {
        "id": 86,
        "title": "Man Short Sleeve Shirt",
        "price": 19.99,
        "quantity": 5,
        "total": 99.95,
        "discountPercentage": 6.83,
        "discountedTotal": 93.12,
        "thumbnail": "x",
      };

      expect(CartItem.fromJson(json).discountedTotal, 93.12);
    });
  });

  group('Cart', () {
    test('fromJson reads id, items and totals', () {
      final json = {
        'id': 209,
        'products': [
          {
            "id": 1,
            "title": "Mascara",
            "price": 9.99,
            "quantity": 2,
            "total": 19.98,
            "discountPercentage": 10.48,
            "discountedPrice": 18,
            "thumbnail": "x",
          }
        ],
        'total': 19.98,
        'discountedTotal': 18,
        'userId': 1,
        'totalProducts': 1,
        'totalQuantity': 2,
      };

      final cart = Cart.fromJson(json);

      expect(cart.id, 209);
      expect(cart.items, hasLength(1));
      expect(cart.totalQuantity, 2);
      expect(cart.isEmpty, isFalse);
    });
  });

  group('CartLineRequest', () {
    test('toJson uses the id/quantity shape the carts API expects', () {
      const line = CartLineRequest(productId: 5, quantity: 3);
      expect(line.toJson(), {'id': 5, 'quantity': 3});
    });
  });
}
