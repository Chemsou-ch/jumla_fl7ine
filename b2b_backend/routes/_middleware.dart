import 'package:b2b_backend/models/auth_context.dart';
import 'package:dart_frog/dart_frog.dart';
import 'package:supabase/supabase.dart';
import 'package:b2b_backend/repositories/orderRepository.dart';
import 'package:b2b_backend/repositories/productRepository.dart';
import 'package:b2b_backend/repositories/profileRepository.dart';
import 'package:b2b_backend/repositories/shipmentRepository.dart';
import 'package:b2b_backend/repositories/adminRepository.dart';

final _supabase = SupabaseClient(
  'https://begxbhnvqyqhxdggixhs.supabase.co',
  'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJlZ3hiaG52cXlxaHhkZ2dpeGhzIiwicm9sZSI6InNlcnZpY2Vfcm9sZSIsImlhdCI6MTc3MTk3MTk1MCwiZXhwIjoyMDg3NTQ3OTUwfQ.-3ieJVSVTNUM0PlT1uThyJdy_Q3PhmJ57n4v5dMoTLs',
  authOptions: const AuthClientOptions(
    authFlowType: AuthFlowType.implicit,
  ),
);

final _orderRepo = OrderRepository(_supabase);
final _productRepo = ProductRepository(_supabase);
final _profileRepo = ProfileRepository(_supabase);
final _shipmentRepo = ShipmentRepository(_supabase);
final _adminRepo = AdminRepository(_supabase);

Handler middleware(Handler handler) {
  return handler
      .use(provider<SupabaseClient>((_) => _supabase))
      .use(provider<OrderRepository>((_) => _orderRepo))
      .use(provider<ProductRepository>((_) => _productRepo))
      .use(provider<ProfileRepository>((_) => _profileRepo))
      .use(provider<ShipmentRepository>((_) => _shipmentRepo))
      .use(provider<AdminRepository>((_) => _adminRepo));
}
