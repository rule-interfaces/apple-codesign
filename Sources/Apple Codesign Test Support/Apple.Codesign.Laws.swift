public import Apple_Codesign

extension Apple.Codesign {
    public enum Laws {}
}

extension Apple.Codesign.Laws {
    public static func signs(
        _ path: Path::Path,
        as identity: Swift.String,
        with codesign: some Apple.Codesign.Interface,
        options: Apple.Codesign.Options
    ) throws(Apple.Codesign.Failure) -> Swift.Bool {
        try codesign.sign(path, as: identity, options: options)
        do throws(Apple.Codesign.Failure) {
            try codesign.verify(path)
        } catch {
            return false
        }
        return codesign.read(path) != nil
    }
}
