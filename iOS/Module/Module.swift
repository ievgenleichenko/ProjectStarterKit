struct Module<View, ViewModel> {
    
    let view: View
    let viewModel: ViewModel
    
    init(view: View, viewModel: ViewModel) {
        self.view = view
        self.viewModel = viewModel
    }
}
