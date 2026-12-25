// Pass arrays between `tensors.nim` and LibTorch, and give one slope that library lacks;
//   not Nim because source cannot reach either: `at::Tensor` is no zeros when empty, while Nim
//   fills new storage by zeros, and slope is C++ class that library calls back (Article II.9).
//   Each other operation of library is one declaration of `tensors.nim`.

#include <torch/torch.h>

namespace tensors {

// Define what library gives, on its way to `Tensor` of Nim, whose one field takes reference.
struct Held {
  void* raw;
  template <class T> operator T() const { T tensor; tensor.raw = raw; return tensor; }
};

// Give array to Nim, with one reference that `=destroy` returns; undefined one is empty there.
static inline Held hold(at::Tensor tensor) {
  return {tensor.defined() ? tensor.unsafeReleaseTensorImpl() : nullptr};
}

// Read array of Nim for one call; empty one is array that library calls undefined.
template <class T> static inline at::Tensor lend(const T& tensor) {
  if (!tensor.raw) return at::Tensor();
  return at::Tensor::wrap_tensor_impl(
    c10::intrusive_ptr<c10::TensorImpl, c10::UndefinedTensorImpl>::unsafe_reclaim_from_nonowning(
      static_cast<c10::TensorImpl*>(tensor.raw)));
}

// Take one more reference to array, or give one back.
static inline void take(void* raw) {
  c10::raw::intrusive_ptr::incref(static_cast<c10::TensorImpl*>(raw));
}
static inline void give(void* raw) {
  c10::raw::intrusive_ptr::decref(static_cast<c10::TensorImpl*>(raw));
}

// Read list of whole numbers that Nim lends.
template <class T> static inline at::IntArrayRef list(const T& lent) {
  return at::IntArrayRef(static_cast<const int64_t*>(lent.first), lent.count);
}

// Take exponential, whose slope is zero where value overflows.
struct Exponential : torch::autograd::Function<Exponential> {
  static at::Tensor forward(torch::autograd::AutogradContext* context, at::Tensor a) {
    auto powers = a.exp();
    context->save_for_backward({powers});
    return powers;
  }

  static torch::autograd::variable_list backward(
      torch::autograd::AutogradContext* context, torch::autograd::variable_list slopes) {
    auto powers = context->get_saved_variables()[0];
    return {at::where(powers.isinf(), at::zeros_like(powers), slopes[0] * powers)};
  }
};

// Divide numbers, and round toward zero where they are whole.
static inline at::Tensor divide(const at::Tensor& a, const at::Tensor& b) {
  return a.is_floating_point() ? at::div(a, b) : at::div(a, b, "trunc");
}

// Lay arrays that Nim lends one after other.
template <class T> static inline at::Tensor join(const T& lent, int64_t dimension) {
  std::vector<at::Tensor> tensors;
  auto first = static_cast<void* const*>(lent.first);
  for (int64_t i = 0; i < lent.count; ++i) {
    take(first[i]);
    tensors.push_back(at::Tensor::wrap_tensor_impl(
      c10::intrusive_ptr<c10::TensorImpl, c10::UndefinedTensorImpl>::reclaim(
        static_cast<c10::TensorImpl*>(first[i]))));
  }
  return at::cat(tensors, dimension);
}

// Slide kernel over one or two last dimensions.
static inline at::Tensor convolve(
    const at::Tensor& a, const at::Tensor& kernel, const at::Tensor& bias, at::IntArrayRef strides,
    at::IntArrayRef spread, int64_t groups) {
  return at::_convolution(
    a, kernel, bias, strides, std::vector<int64_t>(strides.size(), 0), spread, false,
    std::vector<int64_t>(strides.size(), 0), groups, false, false, true, true);
}

// Give loss of alignment, added over speeches; its silent class is first.
static inline at::Tensor align(
    const at::Tensor& scores, const at::Tensor& sounds, at::IntArrayRef steps,
    at::IntArrayRef counts) {
  return at::ctc_loss(scores, sounds, steps, counts, 0, at::Reduction::Sum);
}

}  // namespace tensors

using tensors::Exponential;
using tensors::give;
using tensors::hold;
using tensors::lend;
using tensors::list;
using tensors::take;
