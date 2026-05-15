import 'dart:isolate';

import 'package:auth/data/db.dart';
import 'package:auth/data/user/user.dart';
import 'package:auth/env.dart';
import 'package:auth/generated/auth.pbgrpc.dart';
import 'package:auth/utils.dart';
import 'package:grpc/grpc.dart';
import 'package:jaguar_jwt/jaguar_jwt.dart';
import 'package:stormberry/stormberry.dart';

class AuthRpc extends AuthRpcServiceBase {
  @override
  Future<ResponseDto> deleteUser(ServiceCall call, RequestDto request) async {
    final id = Utils.getIdFromMetadata(call);
    await db.users.deleteOne(id);
    return ResponseDto(message: "success");
  }

  @override
  Future<UserDto> fetchUser(ServiceCall call, RequestDto request) async {
    final id = Utils.getIdFromMetadata(call);
    final user = await db.users.queryUser(id);
    if (user == null) throw GrpcError.notFound('User not found');
    return Utils.convertUserDto(user);
  }

  @override
  Future<TokensDto> refreshToken(ServiceCall call, TokensDto request) async {
    if (request.refreshToken.isEmpty) {
      throw GrpcError.invalidArgument('Refresh token not found');
    }
    final id = Utils.getIdFromToken(request.refreshToken);
    final user = await db.users.queryUser(id);
    if (user == null) throw GrpcError.notFound('User not found');
    return _createTokens(user.id.toString());
  }

  @override
  Future<TokensDto> signIn(ServiceCall call, UserDto request) async {
    if (request.email.isEmpty) {
      throw GrpcError.invalidArgument('Email not found');
    }
    if (request.password.isEmpty) {
      throw GrpcError.invalidArgument('Password not found');
    }

    final hashPassword = Utils.getHastPassword(request.password);
    final users = await db.users.queryUsers(
        QueryParams(where: "email='${Utils.encryptField(request.email)}'"));
    if (users.isEmpty) throw GrpcError.notFound('User not found');
    final user = users[0];
    if (hashPassword != user.password) {
      throw GrpcError.unauthenticated('Password wrong');
    }
    return _createTokens(user.id.toString());
  }

  @override
  Future<TokensDto> signUp(ServiceCall call, UserDto request) async {
    if (request.email.isEmpty) {
      throw GrpcError.invalidArgument('Email not found');
    }
    if (request.password.isEmpty) {
      throw GrpcError.invalidArgument('Password not found');
    }
    if (request.username.isEmpty) {
      throw GrpcError.invalidArgument('Username not found');
    }

    final id = await db.users.insertOne(UserInsertRequest(
      username: request.username,
      email: Utils.encryptField(request.email),
      password: Utils.getHastPassword(request.password),
    ));
    return _createTokens(id.toString());
  }

  @override
  Future<UserDto> updateUser(ServiceCall call, UserDto request) async {
    final id = Utils.getIdFromMetadata(call);

    await db.users.updateOne(UserUpdateRequest(
        id: id,
        password: request.password.isEmpty
            ? null
            : Utils.getHastPassword(request.password),
        username: request.username.isEmpty ? null : request.username,
        email:
            request.email.isEmpty ? null : Utils.encryptField(request.email)));
    final user = await db.users.queryUser(id);
    if (user == null) throw GrpcError.notFound('User not found');
    return Utils.convertUserDto(user);
  }

  TokensDto _createTokens(String id) {
    final accessTokenSet = JwtClaim(
        maxAge: Duration(hours: Env.accessTokenLife),
        otherClaims: {'user_id': id});
    final refreshTokenSet = JwtClaim(
        maxAge: Duration(hours: Env.refreshTokenLife),
        otherClaims: {'user_id': id});

    return TokensDto(
      accessToken: issueJwtHS256(accessTokenSet, Env.sk),
      refreshToken: issueJwtHS256(refreshTokenSet, Env.sk),
    );
  }

  @override
  Future<ListUsersDto> findUser(ServiceCall call, FindDto request) async {
    final limit = int.tryParse(request.limit) ?? 100;
    final offset = int.tryParse(request.offset) ?? 0;
    final key = request.key;
    if (key.isEmpty) return ListUsersDto(users: []);
    final query = "username LIKE '%$key%'";
    final listUsers = await db.users.queryUsers(QueryParams(
      limit: limit,
      offset: offset,
      orderBy: 'username',
      where: query,
    ));
    return await Isolate.run(() => Utils.parseUsers(listUsers));
  }

  @override
  Future<TokensDto> sendSms(ServiceCall call, RequestDto request) {
    // TODO: implement sendSms
    throw UnimplementedError();
  }

  @override
  Future<ResponseDto> signInSms(ServiceCall call, RequestDto request) {
    // TODO: implement signInSms
    throw UnimplementedError();
  }
}
