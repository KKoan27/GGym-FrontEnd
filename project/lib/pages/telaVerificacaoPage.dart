import 'package:flutter/material.dart';
import 'package:project/pages/loginPage.dart';
import 'package:project/services/user_service.dart';

class TelaVerificacao extends StatefulWidget {
  const TelaVerificacao({super.key, required this.userEmail});

  final String userEmail;

  @override
  State<TelaVerificacao> createState() => _VerificationCodeScreenState();
}

class _VerificationCodeScreenState extends State<TelaVerificacao> {
  late List<FocusNode> _focusNodes;
  late List<TextEditingController> _controllers;
  final _senhaController = TextEditingController();
  final _confirmaController = TextEditingController();
  final UserServiceClient _userService = UserServiceClient(
    'https://ggym-backend.onrender.com',
  );
  bool _isLoading = false;
  bool _isResending = false;

  @override
  void initState() {
    super.initState();
    _focusNodes = List.generate(6, (index) => FocusNode());
    _controllers = List.generate(6, (index) => TextEditingController());
  }

  @override
  void dispose() {
    for (var node in _focusNodes) {
      node.dispose();
    }
    for (var controller in _controllers) {
      controller.dispose();
    }
    _senhaController.dispose();
    _confirmaController.dispose();
    super.dispose();
  }

  Future<void> _reenviarCodigo() async {
    setState(() => _isResending = true);
    try {
      await _userService.gerarTokenRecoveryPass(widget.userEmail);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Código reenviado!")));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Não foi possível reenviar o código: $error")),
      );
    } finally {
      if (mounted) {
        setState(() => _isResending = false);
      }
    }
  }

  Future<void> _redefinirSenha() async {
    final code = _controllers.map((controller) => controller.text).join();
    final newPassword = _senhaController.text;

    if (code.length != 6 || int.tryParse(code) == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Digite o código de seis dígitos.")),
      );
      return;
    }
    if (newPassword.isEmpty || newPassword != _confirmaController.text) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("As senhas não coincidem.")));
      return;
    }

    setState(() => _isLoading = true);
    try {
      await _userService.consumirToken(int.parse(code), newPassword);
      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (route) => false,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Senha alterada com sucesso.")),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Não foi possível redefinir a senha: $error")),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _nextField(String value, int index) {
    if (value.length == 1 && index < 5) {
      _focusNodes[index + 1].requestFocus();
    }
    if (value.isEmpty && index > 0) {
      _focusNodes[index - 1].requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(30.0),
            child: Column(
              children: [
                const SizedBox(height: 80),
                Image.asset(
                  'assets/logo.png',
                  height: 220,
                  errorBuilder: (_, __, ___) =>
                      const Icon(Icons.security, size: 100, color: Colors.red),
                ),
                const SizedBox(height: 40),
                const Text(
                  'Insira o código de verificação:',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 60),

                // Campos de Código
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: List.generate(6, (index) {
                    return SizedBox(
                      width: 60,
                      child: TextField(
                        controller: _controllers[index],
                        focusNode: _focusNodes[index],
                        textAlign: TextAlign.center,
                        keyboardType: TextInputType.number,
                        maxLength: 1,
                        onChanged: (value) => _nextField(value, index),
                        style: const TextStyle(
                          fontSize: 32,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                        decoration: const InputDecoration(
                          counterText: "",
                          enabledBorder: UnderlineInputBorder(
                            borderSide: BorderSide(
                              color: Colors.white,
                              width: 2,
                            ),
                          ),
                          focusedBorder: UnderlineInputBorder(
                            borderSide: BorderSide(
                              color: Color(0xFFE50000),
                              width: 2,
                            ),
                          ),
                          fillColor: Colors
                              .transparent, // Remove o fundo cinza padrão do tema global
                        ),
                      ),
                    );
                  }),
                ),

                const SizedBox(height: 30),

                GestureDetector(
                  onTap: _isResending ? null : _reenviarCodigo,
                  child: Text(
                    _isResending ? 'Reenviando...' : 'Reenviar código',
                    style: TextStyle(
                      color: Colors.white54,
                      decoration: TextDecoration.underline,
                      fontSize: 14,
                    ),
                  ),
                ),

                const SizedBox(height: 60),
                const Text(
                  "Crie uma nova senha",
                  style: TextStyle(color: Colors.white, fontSize: 22),
                ),
                const SizedBox(height: 30),

                TextField(
                  controller: _senhaController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: "Nova Senha",
                    prefixIcon: Icon(Icons.lock, color: Color(0xFFE50000)),
                  ),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _confirmaController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: "Confirmar Senha",
                    prefixIcon: Icon(
                      Icons.lock_outline,
                      color: Color(0xFFE50000),
                    ),
                  ),
                ),
                const SizedBox(height: 40),

                ElevatedButton(
                  onPressed: _isLoading ? null : _redefinirSenha,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE50000),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                    minimumSize: const Size(double.infinity, 50),
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text(
                          "Redefinir Senha",
                          style: TextStyle(color: Colors.white, fontSize: 18),
                        ),
                ),
              ],
            ),
          ),
          Positioned(
            top: 50,
            left: 20,
            child: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ],
      ),
    );
  }
}
